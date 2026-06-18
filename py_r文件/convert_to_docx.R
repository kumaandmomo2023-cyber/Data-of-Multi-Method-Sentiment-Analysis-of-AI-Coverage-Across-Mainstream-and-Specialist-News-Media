# Convert manuscript_full.md to .docx using R + officer
# install.packages(c("officer", "flextable"), repos = "https://cloud.r-project.org")

library(officer)
library(flextable)

# Paths
md_path <- "e:/储存Claude code文件/论文8：不同新闻媒体对生成式人工智能情感分析/正文/manuscript_full.md"
docx_path <- "e:/储存Claude code文件/论文8：不同新闻媒体对生成式人工智能情感分析/正文/manuscript_full.docx"

lines <- readLines(md_path, encoding = "UTF-8", warn = FALSE)

doc <- read_docx()

FONT <- "Times New Roman"

# Strip markdown markers
clean_text <- function(txt) {
  txt <- gsub("\\*\\*(.*?)\\*\\*", "\\1", txt)
  txt <- gsub("\\*([^*]+)\\*", "\\1", txt)
  txt
}

# Add a simple paragraph
add_p <- function(doc, text, size = 12, bold = FALSE, align = "left",
                  space_after = 6, space_before = 0, padding_left = 0) {
  fp <- fp_par(
    text.align = align,
    padding.bottom = space_after,
    padding.top = space_before,
    padding.left = padding_left,
    line_spacing = 1.5
  )
  f <- fpar(
    ftext(clean_text(text), prop = fp_text(font.family = FONT, font.size = size, bold = bold)),
    fp_p = fp
  )
  body_add_fpar(doc, f)
}

# Add heading
add_h <- function(doc, text, level) {
  sizes <- c(16, 14, 13, 12)
  sz <- sizes[min(level, 4)]
  sb <- 18 - level * 3
  sa <- 8 - level
  align <- if (level == 1 && grepl("Divergent", text)) "center" else "left"
  fp <- fp_par(
    text.align = align,
    padding.bottom = sa,
    padding.top = sb,
    line_spacing = 1.5
  )
  f <- fpar(
    ftext(clean_text(text), prop = fp_text(font.family = FONT, font.size = sz, bold = TRUE)),
    fp_p = fp
  )
  body_add_fpar(doc, f)
}

# Add reference paragraph
add_ref <- function(doc, text) {
  clean <- clean_text(text)
  fp <- fp_par(
    text.align = "left",
    padding.bottom = 4,
    line_spacing = 1.5
  )
  f <- fpar(
    ftext(clean, prop = fp_text(font.family = FONT, font.size = 11)),
    fp_p = fp
  )
  body_add_fpar(doc, f)
}

# Add table from markdown lines
add_table_md <- function(doc, tbl_lines) {
  if (length(tbl_lines) < 2) return(doc)
  rows <- lapply(tbl_lines, function(ln) {
    if (grepl("^[|[:space:]:-]+$", ln)) return(NULL)  # separator
    trimws(strsplit(gsub("^\\||\\|$", "", ln), "\\|")[[1]])
  })
  rows <- rows[!sapply(rows, is.null)]
  if (length(rows) == 0) return(doc)

  ncols <- max(sapply(rows, length))
  mat <- do.call(rbind, lapply(rows, function(r) {
    c(r, rep("", ncols - length(r)))[1:ncols]
  }))
  df <- as.data.frame(mat, stringsAsFactors = FALSE)
  names(df) <- paste0("V", seq_len(ncols))

  ft <- flextable(df) %>%
    font(fontname = FONT, part = "all") %>%
    fontsize(size = 10, part = "all") %>%
    theme_booktabs() %>%
    autofit()

  body_add_flextable(doc, ft) %>%
    body_add_par("", style = "Normal")
}

# ---- Main ----
i <- 1
table_buf <- character(0)
in_table <- FALSE
in_refs <- FALSE

while (i <= length(lines)) {
  line <- lines[i]
  s <- trimws(line)

  if (grepl("^## References$", s)) {
    in_refs <- TRUE
    doc <- add_h(doc, "References", 2)
    i <- i + 1
    next
  }

  # Table
  if (grepl("^\\|.*\\|$", s)) {
    if (!in_table) { in_table <- TRUE; table_buf <- character(0) }
    table_buf <- c(table_buf, s)
    i <- i + 1
    next
  } else {
    if (in_table) {
      doc <- add_table_md(doc, table_buf)
      table_buf <- character(0)
      in_table <- FALSE
    }
  }

  if (nchar(s) == 0) { i <- i + 1; next }
  if (grepl("^[-=]{10,}$", s) || s == "---") { i <- i + 1; next }

  # Headings
  if (grepl("^#{1,4} ", s)) {
    level <- nchar(regmatches(s, regexpr("^#+", s)))
    doc <- add_h(doc, sub("^#+ ", "", s), level)
  }
  # Blockquote (formula / citation)
  else if (grepl("^>", s)) {
    doc <- add_p(doc, sub("^>\\s*", "", s), size = 11, padding_left = 0.3)
  }
  else {
    if (grepl("^\\*\\*\\[Insert Figure", s)) { i <- i + 1; next }
    if (in_refs) {
      doc <- add_ref(doc, s)
    } else {
      doc <- add_p(doc, s, size = 12)
    }
  }

  i <- i + 1
}

# Flush remaining table
if (in_table && length(table_buf) > 0) {
  doc <- add_table_md(doc, table_buf)
}

print(doc, target = docx_path)
cat("Saved:", docx_path, "\n")
