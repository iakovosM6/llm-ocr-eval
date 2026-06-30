# llm_ocr.R
# Reusable functions for the LLM document-transcription workflow.
# Source this file, then use the functions from a run script.
#
#   pdf_page_to_image()  extract one PDF page as a PNG
#   transcribe_image()   send an image to a vision-language model via OpenRouter
#   compute_cer()        character error rate vs a reference
#   compute_wer()        word error rate vs a reference
#   read_text()          read a text file as a single collapsed string

library(magick)      # read PDF pages as images
library(httr)        # POST request to OpenRouter
library(base64enc)   # encode images as Base64 for the API
library(jsonlite)    # build the JSON payload
library(stringdist)  # edit-distance metrics
library(stringr)     # word splitting


#' Extract a single PDF page as a PNG image
#'
#' @param pdf_path Path to the PDF.
#' @param page Page number to extract.
#' @param out_dir Directory for the output image (created if absent).
#' @param density Rendering resolution in DPI (300 is a good default for OCR).
#' @return Path to the written PNG.
pdf_page_to_image <- function(pdf_path, page, out_dir = "output", density = 300) {
  if (!file.exists(pdf_path)) stop("PDF not found: ", pdf_path)
  dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
  img <- magick::image_read(pdf_path, density = density)[page]
  outfile <- file.path(out_dir, sprintf("page_%03d.png", page))
  magick::image_write(img, path = outfile, format = "png")
  message("Saved: ", outfile)
  outfile
}


#' Encode an image as a Base64 data URL
#'
#' The MIME type is inferred from the file extension so PNG and JPEG both work
#' (the original script mixed the two, which silently corrupts the request).
#' @param image_path Path to the image.
#' @return A `data:` URL string ready for the API payload.
image_data_url <- function(image_path) {
  if (!file.exists(image_path)) stop("Image not found: ", image_path)
  ext  <- tolower(tools::file_ext(image_path))
  mime <- switch(ext, png = "image/png", jpg = , jpeg = "image/jpeg",
                 stop("Unsupported image type: ", ext))
  raw  <- readBin(image_path, "raw", file.info(image_path)$size)
  paste0("data:", mime, ";base64,", base64enc::base64encode(raw))
}


#' Transcribe a document image with a vision-language model via OpenRouter
#'
#' @param image_path Path to the image to transcribe.
#' @param model OpenRouter model id (e.g. "google/gemini-2.5-flash").
#' @param prompt Instruction sent to the model.
#' @param api_key OpenRouter key; read from the OPENROUTER_API_KEY env var by default.
#' @param max_tokens Response length cap.
#' @return A list with `text` (the transcription) and `usage` (token counts).
transcribe_image <- function(image_path,
                             model = "google/gemini-2.5-flash",
                             prompt = "Transcribe exactly only the text. Use placeholders where there is an image.",
                             api_key = Sys.getenv("OPENROUTER_API_KEY"),
                             max_tokens = 3000) {

  if (!nzchar(api_key)) {
    stop("No API key. Set OPENROUTER_API_KEY in your .Renviron (see .Renviron.example).")
  }

  payload <- list(
    model = model,
    messages = list(list(
      role = "user",
      content = list(
        list(type = "text", text = prompt),
        list(type = "image_url",
             image_url = list(url = image_data_url(image_path)))
      )
    )),
    max_tokens = max_tokens
  )

  response <- httr::POST(
    url = "https://openrouter.ai/api/v1/chat/completions",
    httr::add_headers(`Content-Type` = "application/json",
                      Authorization  = paste("Bearer", api_key)),
    body = jsonlite::toJSON(payload, auto_unbox = TRUE)
  )

  if (httr::status_code(response) != 200) {
    stop("API error ", httr::status_code(response), ": ",
         httr::content(response, as = "text", encoding = "UTF-8"))
  }

  parsed <- httr::content(response, as = "parsed", type = "application/json")
  list(text  = parsed$choices[[1]]$message$content,
       usage = parsed$usage)
}


#' Read a text file as one collapsed string
read_text <- function(path) {
  paste(readLines(path, encoding = "UTF-8"), collapse = " ")
}


#' Character Error Rate: Levenshtein distance / number of reference characters
compute_cer <- function(ref, hyp) {
  stringdist::stringdist(ref, hyp, method = "lv") / nchar(ref)
}


#' Word Error Rate: word-level edit distance / number of reference words
compute_wer <- function(ref, hyp) {
  ref_words <- stringr::str_split(ref, "\\s+")[[1]]
  hyp_words <- stringr::str_split(hyp, "\\s+")[[1]]
  stringdist::stringdist(paste(ref_words, collapse = " "),
                         paste(hyp_words, collapse = " "),
                         method = "lv") / length(ref_words)
}
