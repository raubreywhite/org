#' Count the authored words in text files
#'
#' `words_per_file()` counts the words that an author wrote in each R Markdown,
#' Quarto or Markdown file. It also lists the table cells that hold too many
#' words.
#'
#' @param paths A character vector of paths to `.Rmd`, `.qmd` or `.md` files.
#'   The function reads each file as UTF-8.
#' @param max_cell_words The number of words that a table cell may hold. A cell
#'   with more words is listed in the attribute `long_cells`. One whole number
#'   that is zero or more, or `Inf`.
#' @return A named integer vector, one element per path. Each name is the path,
#'   and each value is the number of authored words in that file.
#'
#'   The attribute `long_cells` is a data.frame with one row per table cell that
#'   holds more than `max_cell_words` words. It has no rows when there is no
#'   such cell. Its columns are:
#'   - `file`: the path of the file.
#'   - `words`: the number of words in the cell.
#'   - `text`: the first ten words of the cell, as pandoc read them. Search the
#'     file for a few of them to find the cell. The file can hold markup between
#'     them.
#' @details
#' pandoc reads each file as Markdown, and the function counts the words of what
#' pandoc read. A word is a run of characters without white space that holds a
#' letter or a digit. A no-break space is white space.
#'
#' These parts count:
#' - headings, paragraphs, lists, quotations and footnotes. The marker of a list
#'   item or footnote does not count.
#' - the text of links that is not the address itself, and the captions of images and tables.
#' - text inside `<div>` and other blocks that are not a table.
#' - inline code: one word for each run without white space.
#'
#' These parts do not count:
#' - the YAML header, code blocks and chunks, and the values of inline `r` code.
#' - formulas, HTML comments, HTML tags and link targets.
#' - the cells of tables. The attribute `long_cells` lists the long ones.
#' - a section with the heading "References" or "Bibliography", up to the next
#'   heading of its level or higher. The section also ends with the quotation,
#'   list item, footnote, cell or `<div>` that holds its heading.
#'
#' A code fence or a comment without an end is ordinary text to pandoc, so its
#' words count.
#'
#' The function needs pandoc. It uses the first one that it finds: on the search
#' path, in the folder `RSTUDIO_PANDOC`, or in Quarto. It stops when there is no
#' pandoc, when pandoc cannot read a file, and when a file is not UTF-8.
#' @examples
#' f <- file.path(tempdir(), "org_words_example.Rmd")
#' writeLines(c(
#'   "# Two words",
#'   "",
#'   "Four words and `code`.",
#'   "",
#'   "```{r}",
#'   "x <- 'code in a fence does not count'",
#'   "```",
#'   "",
#'   "| Header | Other header |",
#'   "|---|---|",
#'   "| a cell | a cell with five words |"
#' ), f)
#'
#' org::words_per_file(f) # 6
#'
#' # The table cells with more than four words
#' attr(org::words_per_file(f, max_cell_words = 4), "long_cells")
#'
#' unlink(f)
#' @family file utilities
#' @seealso [loc_per_file()], which counts the code lines in R files.
#' @export
words_per_file <- function(paths, max_cell_words = 30L) {
  if (!is.character(paths)) {
    stop("paths must be a character vector.", call. = FALSE)
  }
  if (!is_loc_limit(max_cell_words)) {
    stop(
      "max_cell_words must be one whole number that is zero or more, or Inf.",
      call. = FALSE
    )
  }

  pandoc <- words_pandoc()
  files <- lapply(
    paths,
    words_one_file,
    max_cell_words = max_cell_words,
    pandoc = pandoc
  )
  retval <- vapply(files, function(x) return(x$words), integer(1))
  names(retval) <- paths

  no_cells <- data.frame(
    file = character(),
    words = integer(),
    text = character(),
    stringsAsFactors = FALSE
  )
  long_cells <- lapply(files, function(x) return(x$long_cells))
  attr(retval, "long_cells") <- do.call(rbind, c(list(no_cells), long_cells))
  return(retval)
}

# The command that runs pandoc, and the arguments that come first.
#' @noRd
words_pandoc <- function() {
  rstudio <- file.path(Sys.getenv("RSTUDIO_PANDOC"), "pandoc")
  found <- unname(Sys.which(c("pandoc", rstudio, "quarto")))
  if (any(nzchar(found[1:2]))) {
    return(found[nzchar(found)][1])
  }
  if (nzchar(found[3])) {
    return(c(found[3], "pandoc"))
  }
  stop(
    "words_per_file() needs pandoc, and there is none on this computer. ",
    "Install it from https://pandoc.org/installing.html, or set the ",
    "environment variable RSTUDIO_PANDOC to the folder that holds it.",
    call. = FALSE
  )
}

# The words of one file, and its cells with more than `max_cell_words` words.
#' @noRd
words_one_file <- function(path, max_cell_words, pandoc) {
  lines <- words_read(path)
  # The first line is the text, and each line after it is a table cell.
  found <- lapply(words_read_chunks(lines, path, pandoc), words_split)
  n <- lengths(found)
  long <- found[-1][n[-1] > max_cell_words]
  first <- lapply(long, utils::head, 10L)
  return(list(
    words = n[1],
    long_cells = data.frame(
      file = rep(path, length(long)),
      words = lengths(long),
      text = vapply(first, paste, character(1), collapse = " "),
      stringsAsFactors = FALSE
    )
  ))
}

#' @noRd
words_read <- function(path) {
  if (!file.exists(path) || dir.exists(path)) {
    stop(
      "Cannot count the words in ",
      path,
      ", because there is no such file.",
      call. = FALSE
    )
  }
  lines <- readLines(path, warn = FALSE, encoding = "UTF-8")
  bad <- which(!validUTF8(lines))
  if (length(bad) > 0L) {
    stop(
      path,
      ":",
      bad[1],
      ": this line is not UTF-8. Save the file as UTF-8.",
      call. = FALSE
    )
  }
  return(lines)
}

# The text and the cells of a file. pandoc reads a fence with chunk options as
# text, so each header becomes a fence with a mark of its own. A header without a
# code block in the result has no end, and it stays as the author wrote it.
#' @noRd
words_read_chunks <- function(lines, path, pandoc) {
  header <- grep("^[\t >]*`{3,}\\s*\\{.*\\}\\s*$", lines, perl = TRUE)
  repeat {
    marked <- lines
    fence <- sub("^([\t >]*`{3,}).*$", "\\1", lines[header], perl = TRUE)
    marked[header] <- paste0(fence, rep("org-chunk-", length(header)), header)
    out <- words_run_pandoc(marked, path, pandoc)
    is_chunk <- startsWith(out, "chunk\t")
    found <- as.integer(sub("^.*-", "", out[is_chunk]))
    if (all(header %in% found)) {
      break
    }
    header <- intersect(header, found)
  }
  return(out[!is_chunk])
}

# What inst/pandoc/count_words.lua prints for a file.
#' @noRd
words_run_pandoc <- function(lines, path, pandoc) {
  files <- tempfile(c("org_words_in_", "org_words_out_", "org_words_log_"))
  on.exit(unlink(files))
  writeLines(lines, files[1], useBytes = TRUE)
  filter <- system.file("pandoc", "count_words.lua", package = "org")
  # Without `smart`, the text stays as the author wrote it.
  args <- c("-f", "markdown-smart", "-t", filter, "-o", files[2], files[1])
  status <- system2(
    pandoc[1],
    shQuote(c(pandoc[-1], args)),
    stdout = files[3],
    stderr = files[3]
  )
  if (status != 0L) {
    stop(
      "pandoc cannot read ",
      path,
      ":\n",
      paste(readLines(files[3], warn = FALSE), collapse = "\n"),
      call. = FALSE
    )
  }
  return(readLines(files[2], encoding = "UTF-8"))
}

# The words of a line that the filter printed. Its first field is no text.
#' @noRd
words_split <- function(line) {
  words <- strsplit(sub("^[a-z]+\t", "", line), "[\\s\\p{Z}]+", perl = TRUE)
  return(grep("[\\p{L}\\p{N}]", words[[1]], perl = TRUE, value = TRUE))
}
