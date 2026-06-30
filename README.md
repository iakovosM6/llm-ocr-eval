# llm-ocr-eval

Transcribing document images with vision-language models (via [OpenRouter](https://openrouter.ai))
and evaluating the output against a reference using **Character Error Rate (CER)** and
**Word Error Rate (WER)**.

Teaching material from the methods spring school *AI for Social Science Research*
(Panteion University, 2026). The workflow is a practical template for turning scanned
or PDF documents into machine-readable text and judging how good the transcription is.

## What it does
1. Extracts a page from a PDF as a high-resolution image.
2. Sends the image to a vision-language model and asks for a faithful transcription.
3. Compares the model output to a hand-corrected reference with CER and WER.
4. Repeats across models so they can be compared on the same pages.

## Setup
**System dependency:** the `magick` R package needs ImageMagick installed
(`brew install imagemagick` on macOS; `apt install libmagick++-dev` on Debian/Ubuntu).

**R packages:**
```r
install.packages(c("magick", "httr", "base64enc", "jsonlite", "stringdist", "stringr"))
```

**API key:** copy `.Renviron.example` to `.Renviron`, add your OpenRouter key, and
restart R. The key is read from the environment and never written into the scripts.
`.Renviron` is git-ignored so it is never committed.

## Usage
Put your PDF and a hand-corrected reference transcription in `data/`, edit the CONFIG
block at the top of `R/01_run_example.R`, then run it from the repository root:
```r
source("R/01_run_example.R")
```
Transcriptions and an `ocr_evaluation.csv` table are written to `output/`.

## Metrics
- **CER** = edit distance between reference and output, divided by reference characters.
- **WER** = the same at the word level, divided by reference words.

Lower is better. A single page is noisy, so average across several pages before
drawing conclusions about which model transcribes a given document type best.

## Data
No documents or transcriptions are included. Bring your own PDF and reference text;
both stay local and are git-ignored.

## License
MIT (see `LICENSE`).

## Contact
Iakovos Makropoulos — iakovos.makropoulos@strath.ac.uk
