# A project home whose R/ folder references the packages in `pkgs` with `::`.
local_project_using <- function(pkgs, env = parent.frame()) {
  base <- tempfile("org_pkg_")
  # Delete the folder when the calling test ends.
  do.call(
    on.exit,
    list(bquote(unlink(.(base), recursive = TRUE)), add = TRUE),
    envir = env
  )
  home <- file.path(base, "home")
  dir.create(file.path(home, "R"), recursive = TRUE)
  writeLines(
    sprintf("f_%d <- function() %s::g()", seq_along(pkgs), pkgs),
    file.path(home, "R", "uses.R")
  )
  return(list(home = home, results = file.path(base, "results")))
}

init_quietly <- function(p, ...) {
  suppressMessages(
    initialize_project(home = p$home, results = p$results, ...)
  )
}

test_that("an undeclared missing package stops initialize_project()", {
  p <- local_project_using("pkgthatdoesnotexist")
  expect_error(
    init_quietly(p),
    "Missing packages: pkgthatdoesnotexist",
    fixed = TRUE
  )
})

test_that("a declared missing package does not stop initialize_project()", {
  p <- local_project_using("pkgthatdoesnotexist")
  expect_no_error(
    init_quietly(p, packages_missing_ok = "pkgthatdoesnotexist")
  )
})

test_that("a declared package does not hide another missing package", {
  p <- local_project_using(c("pkgthatdoesnotexist", "pkgalsomissing"))
  expect_error(
    init_quietly(p, packages_missing_ok = "pkgthatdoesnotexist"),
    "Missing packages: pkgalsomissing\n",
    fixed = TRUE
  )
})

test_that("a declared package that is installed changes nothing", {
  p <- local_project_using("testthat")
  expect_no_error(init_quietly(p, packages_missing_ok = "testthat"))

  p <- local_project_using("pkgthatdoesnotexist")
  expect_error(
    init_quietly(p, packages_missing_ok = "testthat"),
    "Missing packages: pkgthatdoesnotexist",
    fixed = TRUE
  )
})

test_that("install_missing_packages = TRUE does not install a declared package", {
  installed <- list()
  local_mocked_bindings(
    install_packages = function(pkgs) {
      installed[[length(installed) + 1]] <<- pkgs
    }
  )
  p <- local_project_using(c("pkgthatdoesnotexist", "pkgalsomissing"))
  init_quietly(
    p,
    install_missing_packages = TRUE,
    packages_missing_ok = "pkgthatdoesnotexist"
  )
  expect_identical(installed, list("pkgalsomissing"))

  installed <- list()
  p <- local_project_using("pkgthatdoesnotexist")
  init_quietly(
    p,
    install_missing_packages = TRUE,
    packages_missing_ok = "pkgthatdoesnotexist"
  )
  expect_identical(installed, list())
})

test_that("packages_missing_ok must be a character vector of package names", {
  p <- local_project_using("pkgthatdoesnotexist")
  for (bad in list(1, TRUE, NULL, NA_character_, c("qs", NA), "")) {
    expect_error(
      init_quietly(p, packages_missing_ok = bad),
      "`packages_missing_ok` must be a character vector of package names",
      fixed = TRUE
    )
  }
})
