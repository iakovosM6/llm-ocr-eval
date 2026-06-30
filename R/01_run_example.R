# 01_run_example.R
# End-to-end demonstration: PDF page -> image -> model transcription -> CER/WER.
# Run from the repository root. Edit the paths in the CONFIG block to your files.

source("R/llm_ocr.R")

# ---- CONFIG: point these at your own files in data/ ----
pdf_path  <- "data/your_document.pdf"   # the PDF to transcribe
page      <- 100                        # which page to extract
reference <- "data/reference.txt"       # a hand-corrected transcription of that page
models    <- c("google/gemini-2.5-flash", "google/gemini-2.0-flash-001")


# ---- 1. Extract the page as an image ----
image_path <- pdf_page_to_image(pdf_path, page = page)


# ---- 2. Transcribe with each model and save the output ----
dir.create("output", showWarnings = FALSE)

transcriptions <- lapply(models, function(m) {
  res <- transcribe_image(image_path, model = m)
  out <- file.path("output", paste0("transcript_", gsub("[/.]", "_", m), ".txt"))
  writeLines(res$text, out)
  tok <- if (is.null(res$usage$total_tokens)) NA else res$usage$total_tokens
  message(m, " -> ", out, "  (tokens: ", tok, ")")
  res$text
})
names(transcriptions) <- models


# ---- 3. Evaluate against the reference ----
ref <- read_text(reference)

results <- data.frame(
  model = models,
  CER   = vapply(transcriptions, function(t) compute_cer(ref, t), numeric(1)),
  WER   = vapply(transcriptions, function(t) compute_wer(ref, t), numeric(1)),
  row.names = NULL
)

print(results)
write.csv(results, "output/ocr_evaluation.csv", row.names = FALSE)

# Tip: lower CER/WER is better. Repeat across several pages and average to compare
# models fairly rather than judging on a single page.
