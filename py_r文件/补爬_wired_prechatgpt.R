# ============================================================
# Wired pre-ChatGPT 补爬 — 独立脚本，不依赖 scraper_ai_news.R
# ============================================================
library(httr)
library(xml2)
library(rvest)
library(stringr)
library(dplyr)
library(readr)
library(purrr)
library(tibble)

# —— 配置 ——
BASE_DIR       <- "e:/储存Claude code文件/熟悉一下/论文1/corpus"
CLEANED_DIR    <- file.path(BASE_DIR, "cleaned")
METADATA_CSV   <- file.path(BASE_DIR, "metadata.csv")
PROJ_DIR       <- "e:/储存Claude code文件/论文8：不同新闻媒体对生成式人工智能情感分析"

DATE_START     <- as.Date("2020-01-01")
DATE_END       <- as.Date("2022-10-31")   # pre-ChatGPT cutoff
MIN_WORDS      <- 300L
UA             <- "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"

WIRED_SITEMAP  <- "https://www.wired.com/sitemap.xml"
INDEX_FILTER   <- "sitemap-(2020|2021|2022)-"

KEYWORDS <- c(
  "artificial intelligence", "machine learning", "ChatGPT", "GPT-4",
  "large language model", "deep learning", "generative AI"
)

# 扩充版 URL/标题过滤词 — 覆盖 pre-2022 Wired 风格
URL_KW <- c(
  "artificial", "machine-learning", "chatgpt",
  "gpt-4", "gpt-5", "openai", "large-language-model", "llm",
  "deep-learning", "neural", "generative", "generative-ai",
  "robot", "algorithm", "autonomous", "data-science"
)

# —— 工具函数 ——
safe_get <- function(url, max_retries = 3L) {
  for (attempt in seq_len(max_retries)) {
    Sys.sleep(runif(1, 2, 4))
    resp <- tryCatch(
      GET(url, user_agent(UA), timeout(30)),
      error = function(e) NULL
    )
    if (is.null(resp)) next
    if (status_code(resp) == 404L) return(NULL)
    if (status_code(resp) == 429L) { Sys.sleep(60 * attempt); next }
    if (http_error(resp)) { Sys.sleep(10 * attempt); next }
    return(resp)
  }
  NULL
}

wc <- function(txt) length(str_split_1(str_squish(txt), " "))

has_keyword <- function(txt) {
  clean <- str_replace_all(txt, "<[^>]+>", " ")
  clean <- str_replace_all(clean, "\\s+", " ")
  t     <- tolower(str_sub(clean, 1, 20000))
  any(map_lgl(KEYWORDS, ~ str_detect(t, fixed(tolower(.x)))))
}

extract_jsonld <- function(html_text) {
  pg <- tryCatch(read_html(html_text), error = function(e) NULL)
  if (is.null(pg)) return(NULL)
  scripts <- pg %>% html_elements('script[type="application/ld+json"]')
  if (length(scripts) == 0) return(NULL)
  for (s in scripts) {
    json_str <- html_text(s)
    parsed   <- tryCatch(jsonlite::fromJSON(json_str, simplifyVector = TRUE), error = function(e) NULL)
    if (is.null(parsed)) next
    items <- if (!is.null(parsed$`@graph`)) parsed$`@graph` else list(parsed)
    for (item in items) {
      at_type <- item$`@type`
      if (is.null(at_type) || !any(at_type %in% c("NewsArticle", "Article"))) next
      body  <- item$articleBody
      title <- item$headline
      date  <- item$datePublished
      if (is.null(body) || nchar(body) < 100) next
      return(list(
        body  = str_squish(str_replace_all(body, "\\s+", " ")),
        title = if (!is.null(title)) title else "",
        date  = if (!is.null(date)) str_sub(date, 1, 10) else ""
      ))
    }
  }
  NULL
}

extract_body <- function(html_text) {
  ld <- extract_jsonld(html_text)
  if (!is.null(ld) && wc(ld$body) >= MIN_WORDS) return(ld$body)
  pg <- tryCatch(read_html(html_text), error = function(e) NULL)
  if (is.null(pg)) return("")
  junk <- pg %>% html_elements("script,style,nav,footer,header,aside,noscript,iframe,[class*='ad'],[class*='sidebar'],[class*='related']")
  if (length(junk) > 0) xml_remove(junk)
  selectors <- c("article", "div.article-body", "div.article__body",
                 "div.body__inner-container", "div.content")
  for (sel in selectors) {
    container <- pg %>% html_element(sel)
    if (length(container) == 0) next
    paras <- container %>% html_elements("p") %>% html_text(trim = TRUE)
    txt   <- str_squish(paste(paras, collapse = " "))
    if (wc(txt) > 100) return(txt)
    txt <- container %>% html_text(trim = TRUE) %>% str_squish()
    if (wc(txt) > 100) return(txt)
  }
  paras <- pg %>% html_elements("p") %>% html_text(trim = TRUE)
  str_squish(paste(paras, collapse = " "))
}

assign_period <- function(d) {
  d <- tryCatch(as.Date(d), error = function(e) NA)
  if (is.na(d)) return("unknown")
  if (d < as.Date("2022-11-01")) return("pre_chatgpt")
  if (d <= as.Date("2023-12-31")) return("peak_hype")
  return("normalization")
}

parse_sitemap_index <- function(xml_text) {
  sm <- tryCatch(read_xml(xml_text), error = function(e) NULL)
  if (is.null(sm)) return(character())
  ns   <- c(sm = "http://www.sitemaps.org/schemas/sitemap/0.9")
  locs <- sm %>% xml_find_all(".//sm:sitemap/sm:loc|.//sitemap/loc", ns) %>% xml_text()
  locs[!is.na(locs) & locs != ""]
}

parse_sitemap_articles <- function(xml_text) {
  sm <- tryCatch(read_xml(xml_text), error = function(e) NULL)
  if (is.null(sm)) return(tibble())
  ns <- c(sm = "http://www.sitemaps.org/schemas/sitemap/0.9",
          news = "http://www.google.com/schemas/sitemap-news/0.9")
  url_nodes <- sm %>% xml_find_all(".//sm:url", ns)
  if (length(url_nodes) == 0) url_nodes <- sm %>% xml_find_all(".//url")
  results <- map_dfr(url_nodes, function(u) {
    loc <- u %>% xml_find_first(".//sm:loc|.//loc", ns) %>% xml_text()
    if (is.na(loc) || loc == "" || !str_detect(loc, "/story/")) return(tibble())
    title <- u %>% xml_find_first(".//news:title", ns) %>% xml_text()
    if (is.na(title)) title <- ""
    # URL + title keyword filter
    loc_hit <- any(str_detect(tolower(loc),   fixed(URL_KW)))
    tit_hit <- any(str_detect(tolower(title), fixed(URL_KW)))
    if (!loc_hit && !tit_hit) return(tibble())
    lastmod <- u %>% xml_find_first(".//sm:lastmod|.//lastmod", ns) %>% xml_text()
    pubdate <- u %>% xml_find_first(".//news:publication_date", ns) %>% xml_text()
    date_str <- if (!is.na(lastmod) && lastmod != "") str_sub(lastmod, 1, 10)
                else if (!is.na(pubdate) && pubdate != "") str_sub(pubdate, 1, 10)
                else ""
    if (date_str == "") return(tibble())
    d <- tryCatch(as.Date(date_str), error = function(e) NA)
    if (is.na(d) || d < DATE_START || d > DATE_END) return(tibble())
    tibble(url = loc, date = date_str, title = title)
  })
  results
}

# —— 主流程 ——
cat("\n========== Wired pre-ChatGPT 补爬 ==========\n")
cat("日期范围:", as.character(DATE_START), "~", as.character(DATE_END), "\n")
cat("目标: 补充 2020-01-01 至 2022-10-31 的 Wired AI 文章\n\n")

# Step 1: 获取 sitemap index
cat("[1/4] 获取 sitemap index...\n")
idx_resp <- safe_get(WIRED_SITEMAP)
if (is.null(idx_resp)) stop("无法获取 Wired sitemap index")
sub_urls <- parse_sitemap_index(content(idx_resp, "text", encoding = "UTF-8"))
sub_urls <- sub_urls[str_detect(sub_urls, INDEX_FILTER)]
cat(sprintf("  找到 %d 个相关子 sitemap\n", length(sub_urls)))

# Step 2: 解析所有子 sitemap
cat("\n[2/4] 解析子 sitemap...\n")
article_list <- tibble()
for (su in sub_urls) {
  resp <- safe_get(su)
  if (is.null(resp)) next
  articles <- parse_sitemap_articles(content(resp, "text", encoding = "UTF-8"))
  article_list <- bind_rows(article_list, articles)
}
cat(sprintf("  候选文章: %d 篇\n", nrow(article_list)))

# Step 3: 下载 + 筛选
cat("\n[3/4] 下载并筛选...\n")
meta_new <- tibble()
saved <- 0L
for (i in seq_len(nrow(article_list))) {
  if (i %% 20 == 0) cat(sprintf("  %d/%d (saved %d)\n", i, nrow(article_list), saved))
  url   <- article_list$url[i]
  date  <- article_list$date[i]
  title <- article_list$title[i]
  resp  <- safe_get(url, max_retries = 2L)
  if (is.null(resp)) next
  html_txt <- content(resp, "text", encoding = "UTF-8")
  ld <- extract_jsonld(html_txt)
  if (!is.null(ld)) {
    if (title == "" && ld$title != "") title <- ld$title
    if (date  == "" && ld$date  != "") date  <- ld$date
  }
  if (!has_keyword(paste(title, str_sub(html_txt, 1, 15000)))) next
  body <- extract_body(html_txt)
  if (wc(body) < MIN_WORDS) next
  tid <- sprintf("WIRED_%s_%03d", gsub("-", "", date), saved + 1)
  fp  <- file.path(CLEANED_DIR, "wired", paste0(tid, ".txt"))
  writeLines(paste0(title, "\n\n", body), fp, useBytes = TRUE)
  meta_new <- bind_rows(meta_new, tibble(
    text_id = tid, outlet = "Wired", date = date,
    period = assign_period(date), word_count = wc(body),
    headline = title, url = url
  ))
  saved <- saved + 1L
}
cat(sprintf("  补爬保存: %d 篇\n", saved))

# Step 4: 更新 metadata
cat("\n[4/4] 更新 metadata...\n")
meta_old <- read_csv(METADATA_CSV, show_col_types = FALSE)
meta_all <- bind_rows(meta_old, meta_new) %>% distinct(text_id, .keep_all = TRUE)
write_csv(meta_all, METADATA_CSV)
write_csv(meta_all, file.path(PROJ_DIR, "metadata.csv"))
meta_all %>% count(outlet, period) %>% print()

# 复制文件到论文8
file.copy(list.files(file.path(CLEANED_DIR, "wired"), full.names = TRUE),
          file.path(PROJ_DIR, "cleaned", "wired"), overwrite = TRUE)
cat("\nDone. Wired 文件已同步到论文8\n")
