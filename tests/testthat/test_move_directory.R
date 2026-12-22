new_dirs <- function() {
  root <- tempfile("org_move_")
  dir.create(root)
  from <- file.path(root, "from")
  to <- file.path(root, "to")
  dir.create(from)
  writeLines("new", file.path(from, "new.txt"))
  return(list(from = from, to = to))
}

test_that("move_directory moves the contents to a new folder", {
  d <- new_dirs()
  org::move_directory(d$from, d$to)
  testthat::expect_identical(list.files(d$to), "new.txt")
  testthat::expect_false(dir.exists(d$from))
})

test_that("move_directory replaces a folder only with overwrite_to = TRUE", {
  d <- new_dirs()
  dir.create(d$to)
  writeLines("old", file.path(d$to, "old.txt"))
  testthat::expect_error(org::move_directory(d$from, d$to), "already exists")
  testthat::expect_identical(list.files(d$to), "old.txt")
  testthat::expect_identical(list.files(d$from), "new.txt")

  org::move_directory(d$from, d$to, overwrite_to = TRUE)
  testthat::expect_identical(list.files(d$to), "new.txt")
})

test_that("move_directory stops on an unusable overwrite_to and moves nothing", {
  # An `&&` alone skips the check of overwrite_to when `to` does not exist.
  for (bad in list(NULL, c(TRUE, FALSE), "yes")) {
    d <- new_dirs()
    testthat::expect_error(org::move_directory(d$from, d$to, overwrite_to = bad))
    testthat::expect_identical(list.files(d$from), "new.txt")
  }
})
