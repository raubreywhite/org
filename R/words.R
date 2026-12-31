#' Count the authored words in text files
#'
#' `words_per_file()` calls [checkit::words_per_file()], whose help page tells
#' what counts. It counts the words that an author wrote in each R Markdown,
#' Quarto or Markdown file. It also lists the table cells with too many words.
#'
#' The function needs the package checkit and the program pandoc. Install checkit
#' with `pak::pak("raubreywhite/checkit")`.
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
#' @examplesIf org:::has_checkit()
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
  stop_without_checkit("words_per_file()")
  return(checkit::words_per_file(paths, max_cell_words = max_cell_words))
}
