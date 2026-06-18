"""
RoBERTa sentiment scoring for AI news articles.
CardiffNLP twitter-roberta-base-sentiment-latest model.

Usage:
    pip install transformers torch
    python roberta_score.py

Output:
    roberta_scores.csv
"""
import csv
from pathlib import Path

BASE_DIR  = Path(__file__).resolve().parent.parent
CLEAN_DIR = BASE_DIR / "cleaned"
OUT_CSV   = Path(__file__).resolve().parent / "roberta_scores.csv"

# ---------- model ----------
MODEL_NAME = "cardiffnlp/twitter-roberta-base-sentiment-latest"

def load_model():
    import torch
    from transformers import AutoTokenizer, AutoModelForSequenceClassification

    print(f"Loading {MODEL_NAME} ...")
    tokenizer = AutoTokenizer.from_pretrained(MODEL_NAME)
    model     = AutoModelForSequenceClassification.from_pretrained(MODEL_NAME)
    device    = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    model.to(device)
    model.eval()
    print(f"Device: {device}")
    return tokenizer, model, device

# ---------- scoring ----------
def chunk_text(text, max_words=250):
    words = text.split()
    for i in range(0, len(words), max_words):
        yield " ".join(words[i:i + max_words])

def score_article(text, tokenizer, model, device):
    import torch
    import torch.nn.functional as F

    sums = {"neg": 0.0, "neu": 0.0, "pos": 0.0}
    n = 0
    for chunk in chunk_text(text):
        inputs = tokenizer(
            chunk, return_tensors="pt", truncation=True, max_length=512
        ).to(device)
        with torch.no_grad():
            logits = model(**inputs).logits
            probs  = F.softmax(logits, dim=-1).squeeze().tolist()
        sums["neg"] += probs[0]
        sums["neu"] += probs[1]
        sums["pos"] += probs[2]
        n += 1

    for k in sums:
        sums[k] = round(sums[k] / n, 4)
    sums["label"] = max(sums, key=sums.get)
    return sums

# ---------- main ----------
def main():
    try:
        import transformers  # noqa
        import torch         # noqa
    except ImportError:
        print("ERROR: pip install transformers torch")
        return

    tokenizer, model, device = load_model()

    results = []
    for outlet in ["ap", "wired"]:
        d = CLEAN_DIR / outlet
        if not d.exists():
            print(f"Skip: {d}")
            continue
        files = sorted(d.glob("*.txt"))
        print(f"\n{outlet.upper()}: {len(files)} files")

        for i, fp in enumerate(files):
            if (i + 1) % 30 == 0:
                print(f"  {i+1}/{len(files)}")

            raw = fp.read_text(encoding="utf-8", errors="replace")
            parts = raw.split("\n", 1)
            headline = parts[0].strip() if parts else ""
            body     = parts[1].strip() if len(parts) > 1 else ""

            if len(body.split()) < 50:
                continue

            text = f"{headline}. {body}"
            try:
                s = score_article(text, tokenizer, model, device)
                results.append({
                    "text_id": fp.stem,
                    "outlet": outlet.upper(),
                    "pos": s["pos"],
                    "neu": s["neu"],
                    "neg": s["neg"],
                    "roberta_label": s["label"],
                })
            except Exception as e:
                print(f"  ERROR [{fp.stem}]: {e}")

    with open(OUT_CSV, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=["text_id","outlet","pos","neu","neg","roberta_label"])
        w.writeheader()
        w.writerows(results)

    print(f"\nDone: {len(results)} articles -> {OUT_CSV}")

if __name__ == "__main__":
    main()
