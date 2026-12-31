#' Count the code lines in R files
#'
#' `loc_per_file()` calls [checkit::loc_per_file()], whose help page gives the
#' rules of the count. A code line is a line that is neither blank nor entirely
#' a comment.
#'
#' The function needs the package checkit. Install it with
#' `pak::pak("raubreywhite/checkit")`.
#'
#' @param paths A character vector of paths to R files.
#' @return A named integer vector, one element per path. Each name is the path,
#'   and each value is the number of code lines in that file.
#' @examplesIf org:::has_checkit()
#' f <- file.path(tempdir(), "org_loc_example.R")
#' writeLines(c(
#'   "# a comment, which does not count",
#'   "",
#'   "x <- 1 # a trailing comment, so the line counts",
#'   "y <- 2"
#' ), f)
#'
#' org::loc_per_file(f) # 2
#'
#' unlink(f)
#' @family file utilities
#' @seealso [initialize_project()], whose `max_loc_per_file` argument uses this
#'   function to stop a project that holds a file above the limit.
#' @export
loc_per_file <- function(paths) {
  stop_without_checkit("loc_per_file()")
  return(checkit::loc_per_file(paths))
}

# The first version of checkit that has the two counters.
#' @noRd
has_checkit <- function() {
  # requireNamespace() does not compare the version of a loaded package in every
  # version of R.
  return(
    requireNamespace("checkit", quietly = TRUE) &&
      numeric_version(getNamespaceVersion("checkit")) >= "2026.12.31"
  )
}

#' @noRd
stop_without_checkit <- function(caller) {
  if (!has_checkit()) {
    stop(
      caller,
      " needs the package checkit, version 2026.12.31 or newer. ",
      "Install it with pak::pak(\"raubreywhite/checkit\"), ",
      "and start R again.",
      call. = FALSE
    )
  }
  return(invisible(NULL))
}

#' Is this one whole number that is zero or more, or Inf?
#'
#' @param x The value to test.
#' @return `TRUE` or `FALSE`.
#' @keywords internal
is_loc_limit <- function(x) {
  if (length(x) != 1 || !is.numeric(x) || is.na(x)) {
    return(FALSE)
  }
  return(x >= 0 && (is.infinite(x) || x == round(x)))
}

#' Error if any file holds more code lines than the limit
#'
#' @param paths Character vector of folder paths to check.
#' @param max_loc The maximum number of code lines a single file may hold.
#' @keywords internal
check_max_loc_per_file <- function(paths, max_loc) {
  if (is.null(max_loc) || identical(max_loc, Inf)) {
    return(invisible(NULL))
  }
  if (!is_loc_limit(max_loc)) {
    stop(
      "max_loc_per_file must be one whole number that is zero or more, or Inf.",
      call. = FALSE
    )
  }

  if (length(paths) == 0) {
    return(invisible(NULL))
  }

  # The same pattern that source_to_environment() uses to pick the files it
  # sources. The gate MUST cover exactly the files that get sourced, so the two
  # patterns have to stay identical.
  files <- unlist(ls_files(paths, regexp = "\\.[rR]$"), use.names = FALSE)
  if (length(files) == 0) {
    return(invisible(NULL))
  }

  counts <- loc_per_file(files)
  over <- counts[counts > max_loc]
  if (length(over) > 0) {
    stop(
      "These files hold more than ",
      max_loc,
      " code lines:\n",
      paste0("  ", names(over), " (", over, ")", collapse = "\n"),
      "\nSplit them, or raise max_loc_per_file.",
      call. = FALSE
    )
  }

  return(invisible(NULL))
}
