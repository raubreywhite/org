#' Extract package names referenced in R files
#'
#' Scans R files for `library()`, `require()`, and `pkg::` usage. Returns a
#' character vector of unique package names.
#'
#' @param paths Character vector of file or directory paths.
#'   `extract_packages()` scans each directory for `.R` files.
#' @return A sorted character vector of unique package names.
#' @keywords internal
extract_packages <- function(paths) {
  files <- character(0)
  for (p in paths) {
    if (dir.exists(p)) {
      files <- c(files, list.files(p, pattern = "\\.[rR]$", full.names = TRUE))
    } else if (file.exists(p)) {
      files <- c(files, p)
    }
  }
  if (length(files) == 0) {
    return(character(0))
  }

  lines <- unlist(lapply(files, readLines, warn = FALSE))

  # library(pkg) and require(pkg) — with or without quotes
  lib_matches <- regmatches(
    lines,
    gregexpr(
      "(?<=\\b(library|require)\\()[\"']?[a-zA-Z][a-zA-Z0-9.]*[\"']?",
      lines,
      perl = TRUE
    )
  )
  lib_pkgs <- gsub("[\"']", "", unlist(lib_matches))

  # pkg::fn and pkg:::fn
  ns_matches <- regmatches(
    lines,
    gregexpr("\\b[a-zA-Z][a-zA-Z0-9.]*(?=:::?)", lines, perl = TRUE)
  )
  ns_pkgs <- unlist(ns_matches)

  return(sort(unique(c(lib_pkgs, ns_pkgs))))
}

#' Check the packages that may be missing
#'
#' @param packages_missing_ok Any object.
#' @return `NULL`, invisibly. Stops if `packages_missing_ok` is not a
#'   character vector of package names.
#' @noRd
check_packages_missing_ok <- function(packages_missing_ok) {
  if (
    !is.character(packages_missing_ok) ||
      anyNA(packages_missing_ok) ||
      any(packages_missing_ok == "")
  ) {
    stop(
      "`packages_missing_ok` must be a character vector of package names, ",
      "with no NA and no empty string.",
      call. = FALSE
    )
  }
  return(invisible(NULL))
}

#' Find missing packages referenced in R files
#'
#' @param paths Character vector of file or directory paths to scan.
#' @param packages_missing_ok Character vector of package names that may be
#'   missing. `find_missing_packages()` does not return them.
#' @return Character vector of missing package names.
#' @keywords internal
find_missing_packages <- function(paths, packages_missing_ok = character()) {
  pkgs <- extract_packages(paths)
  installed <- utils::installed.packages()[, "Package"]
  base_pkgs <- rownames(utils::installed.packages(priority = "base"))
  return(setdiff(pkgs, c(installed, base_pkgs, packages_missing_ok)))
}

#' Error if packages are missing
#'
#' @param paths Character vector of file or directory paths to scan.
#' @param packages_missing_ok Character vector of package names that may be
#'   missing.
#' @keywords internal
check_missing_packages <- function(paths, packages_missing_ok = character()) {
  missing <- find_missing_packages(paths, packages_missing_ok)
  if (length(missing) > 0) {
    stop(
      "Missing packages: ",
      paste(missing, collapse = ", "),
      "\nRun with install_missing_packages = TRUE to install them.",
      call. = FALSE
    )
  }
}

#' Install missing packages referenced in R files
#'
#' @param paths Character vector of file or directory paths to scan.
#' @param packages_missing_ok Character vector of package names that may be
#'   missing. `do_install_missing_packages()` does not install them.
#' @return Invisible character vector of packages that were installed.
#' @keywords internal
do_install_missing_packages <- function(
  paths,
  packages_missing_ok = character()
) {
  missing <- find_missing_packages(paths, packages_missing_ok)

  if (length(missing) == 0) {
    message("All packages already installed.")
    return(invisible(character(0)))
  }

  message("Installing missing packages: ", paste(missing, collapse = ", "))
  install_packages(missing)

  return(invisible(missing))
}

#' Install packages with pak, or with install.packages() if pak is missing
#'
#' @param pkgs Character vector of package names.
#' @noRd
install_packages <- function(pkgs) {
  if (requireNamespace("pak", quietly = TRUE)) {
    return(pak::pak(pkgs))
  } else {
    return(utils::install.packages(pkgs))
  }
}
