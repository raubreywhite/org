strip_trailing_forwardslash <- function(
  x,
  encode_from = "UTF-8",
  encode_to = "latin1"
) {
  if (is.null(x)) {
    return(NULL)
  }
  retval <- sub("/$", "", x)

  if (requireNamespace("glue", quietly = TRUE)) {
    for (i in seq_along(retval)) {
      retval[i] <- glue::glue(retval[i], .envir = parent.frame(n = 1))
    }
  }
  if (.Platform$OS.type == "windows") {
    retval <- iconv(retval, from = encode_from, to = encode_to)
  }
  return(retval)
}

strip_and_then_add_trailing_forwardslash <- function(
  x,
  encode_from = "UTF-8",
  encode_to = "latin1"
) {
  retval <- strip_trailing_forwardslash(x, encode_from, encode_to)
  retval <- paste0(retval, "/")
  return(retval)
}

create_dir <- function(folder) {
  return(dir.create(folder, showWarnings = FALSE, recursive = TRUE))
}

#' Construct file path from components
#'
#' Joins path components with forward slashes, so the path format is the same
#' across operating systems. Handles multiple components and replaces each run of
#' slashes with one slash. Slashes at the start of a path stay, for example `//`
#' of a network path.
#'
#' @param ... Character vectors to join with "/" as the separator. `path()`
#'   recycles them against each other, the same way [base::file.path()] does, so
#'   one component of length 3 and one of length 1 give three paths.
#' @return A character vector containing the constructed path. It is
#'   `character(0)` if any component has length zero.
#' @examples
#' org::path("home", "user", "data.csv")  # Returns "home/user/data.csv"
#' org::path("home//user", "data.csv")    # Returns "home/user/data.csv"
#'
#' # Components are recycled, so one call builds several paths
#' org::path("home", c("a.csv", "b.csv"))
#' @family file utilities
#' @seealso `vignette("org")`, whose "Construct paths" section shows how
#'   this function is used in an analysis.
#' @export
path <- function(...) {
  dots <- list(...)
  if (length(dots) == 0) {
    return(character(0))
  }

  if (length(dots) == 1) {
    retval <- dots[[1]]
  } else {
    # A zero-length component means there is no path to build. paste() would
    # instead treat it as "" and return a path with an empty segment.
    if (any(vapply(dots, length, integer(1)) == 0L)) {
      return(character(0))
    }
    retval <- do.call(paste, c(dots, list(sep = "/")))
  }

  retval <- gsub("([^/])/{2,}", "\\1/", retval)
  return(retval)
}

ls_files_int <- function(
  path = ".",
  regexp = NULL
) {
  if (path == ".") {
    path <- getwd()
  } else if (length(grep("^\\./", path))) {
    # Keep the "/" after the ".", or "./x" becomes "<wd>x" and lists nothing.
    path <- paste0(getwd(), substring(path, 2L))
  }
  path <- normalizePath(path, mustWork = FALSE)
  retval <- list.files(
    path = path,
    pattern = regexp,
    full.names = TRUE,
    include.dirs = TRUE
  )
  # remove @eaDir
  eaDir_grep <- grep("@eaDir", retval)
  if (length(eaDir_grep) > 0) {
    retval <- retval[-eaDir_grep]
  }
  return(retval)
}
ls_files_int_vectorized <- Vectorize(
  ls_files_int,
  vectorize.args = "path",
  USE.NAMES = FALSE
)

#' List the files and directories directly inside a folder
#'
#' `ls_files()` is equivalent to the Unix `ls` command, and it works across
#' platforms. It can list files and directories that match a regular expression
#' pattern.
#'
#' @param path A character vector of one or more paths to search. A relative
#'   path, for example `"."` or `"./x"`, is relative to the working directory.
#' @param regexp A regular expression pattern to filter files and directories.
#' @return A character vector of file and directory paths.
#' @details
#' `ls_files()`:
#' - Handles both single and multiple paths.
#' - Supports regular expression filtering.
#' - Removes system-specific directories (e.g., @eaDir).
#' - Returns full paths.
#' @examples
#' home <- file.path(tempdir(), "org_ls_files_example")
#' dir.create(file.path(home, "R"), recursive = TRUE)
#' file.create(file.path(home, c("Run.R", "notes.txt", "R/table_1.R")))
#'
#' # List all files and folders in one folder
#' basename(org::ls_files(home))
#'
#' # List only R files
#' basename(org::ls_files(home, regexp = "\\.R$"))
#'
#' # List files in several folders
#' org::ls_files(c(home, file.path(home, "R")), regexp = "\\.R$")
#'
#' unlink(home, recursive = TRUE)
#' @family file utilities
#' @seealso `vignette("org")`, whose "When a function is missing" section uses
#'   this function to check which files a project will source.
#' @export
ls_files <- function(
  path = ".",
  regexp = NULL
) {
  retval <- ls_files_int_vectorized(
    path = path,
    regexp = regexp
  )
  if (length(path) == 1 && !is.null(ncol(retval))) {
    retval <- retval[, 1]
  } else if (length(path) == 1 && is.list(retval)) {
    retval <- retval[[1]]
  }
  return(retval)
}

#' Create a function to write to a specific file
#'
#' Creates a closure that writes to a specified file path. Use it to create
#' several functions that write to different files with the same behavior.
#'
#' @param filepath The path to the file to write to.
#' @return A function that writes to the specified file. It takes these
#'   parameters:
#'   - `...`: Content to write.
#'   - `sep`: Separator between elements (default: "").
#'   - `append`: Whether to append to existing content (default: TRUE).
#' @keywords internal
cat_to_filepath_function_factory <- function(filepath) {
  force(filepath)
  return(function(..., sep = "", append = TRUE) {
    return(cat(..., file = filepath, sep = sep, append = append))
  })
}

#' Move a directory and its contents
#'
#' Moves a directory and all its contents to a new location. Can optionally
#' overwrite the destination if it already exists.
#'
#' @param from Source directory path.
#' @param to Destination directory path.
#' @param overwrite_to Whether to overwrite existing destination (default: FALSE).
#' @return Nothing. Creates the destination directory and moves all contents.
#' @details
#' `move_directory()`:
#' - Creates the destination directory if it does not exist.
#' - Copies all files and subdirectories recursively.
#' - Removes the source directory after a successful copy.
#' - Fails if the source does not exist, or if the destination exists and
#'   `overwrite_to` is `FALSE`.
#' @examples
#' from <- file.path(tempdir(), "org_move_from")
#' to <- file.path(tempdir(), "org_move_to")
#' dir.create(from, showWarnings = FALSE)
#' writeLines("first", file.path(from, "a.txt"))
#'
#' # Move a directory
#' org::move_directory(from, to)
#' dir.exists(from) # FALSE, the source is gone
#' list.files(to) # "a.txt"
#'
#' # Move and overwrite existing directory. The destination is replaced,
#' # not merged, so "a.txt" does not survive.
#' dir.create(from, showWarnings = FALSE)
#' writeLines("second", file.path(from, "b.txt"))
#' org::move_directory(from, to, overwrite_to = TRUE)
#' list.files(to) # "b.txt"
#'
#' unlink(to, recursive = TRUE)
#' @family file utilities
#' @seealso `vignette("org")` for the layout of a project.
#' @export
move_directory <- function(from, to, overwrite_to = FALSE) {
  stopifnot(length(from) == 1)
  stopifnot(length(to) == 1)
  stopifnot(length(overwrite_to) == 1)
  if (!overwrite_to && file.exists(to)) {
    stop(to, " already exists.", call. = FALSE)
  }
  if (!dir.exists(from)) {
    stop(from, " doesn't exist/isn't a directory", call. = FALSE)
  }

  unlink(to, recursive = TRUE, force = TRUE)
  create_dir(to)

  file.copy(
    from = ls_files(from),
    to = to,
    recursive = TRUE
  )

  return(unlink(
    strip_trailing_forwardslash(from),
    recursive = TRUE,
    force = TRUE
  ))
}
