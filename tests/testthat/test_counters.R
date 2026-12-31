test_that("the counters give the results of checkit", {
  testthat::skip_if_not_installed("checkit", "2026.12.31")
  f <- tempfile("org_counters_", fileext = ".R")
  g <- tempfile("org_counters_", fileext = ".md")
  on.exit(unlink(c(f, g)))
  writeLines(c("# a comment", "", "x <- 1", "y <- 2"), f)
  writeLines(c("Two words", "", "| a b |", "|---|", "| c |"), g)

  testthat::expect_identical(loc_per_file(f), stats::setNames(2L, f))
  testthat::expect_identical(loc_per_file(f), checkit::loc_per_file(f))

  words <- words_per_file(g, max_cell_words = 1)
  testthat::expect_identical(as.integer(words), 2L)
  testthat::expect_identical(attr(words, "long_cells")$text, "a b")
  testthat::expect_identical(
    words,
    checkit::words_per_file(g, max_cell_words = 1)
  )
})

test_that("without checkit, the counters tell what to install", {
  testthat::local_mocked_bindings(has_checkit = function() return(FALSE))
  text <- "needs the package checkit.*pak::pak\\(\"raubreywhite/checkit\"\\)"
  testthat::expect_error(loc_per_file("a.R"), text)
  testthat::expect_error(words_per_file("a.md"), text)
})

test_that("only a finite max_loc_per_file needs checkit", {
  testthat::local_mocked_bindings(has_checkit = function() return(FALSE))
  home <- tempfile("org_no_checkit_")
  on.exit(unlink(home, recursive = TRUE), add = TRUE)
  dir.create(file.path(home, "R"), recursive = TRUE)
  writeLines("x <- 1", file.path(home, "R", "a.R"))
  start <- function(...) {
    return(initialize_project(
      env = new.env(),
      home = home,
      folders_to_be_sourced = "R",
      ...
    ))
  }
  testthat::expect_equal(start()$env$x, 1)
  testthat::expect_error(
    start(max_loc_per_file = 10),
    "needs the package checkit"
  )
})

test_that("an older checkit that is already loaded does not count", {
  testthat::skip_if_not_installed("checkit")
  testthat::local_mocked_bindings(
    getNamespaceVersion = function(ns) return(c(version = "2026.12.9")),
    .package = "base"
  )
  testthat::expect_false(has_checkit())
})
