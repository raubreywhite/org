# Changelog

## Version 2026.12.31

- [`loc_per_file()`](https://www.rwhite.no/org/reference/loc_per_file.md)
  and
  [`words_per_file()`](https://www.rwhite.no/org/reference/words_per_file.md)
  now call the functions of the same name in the package checkit, with
  the same results. Install it with `pak::pak("raubreywhite/checkit")`.
  [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md)
  needs checkit only when `max_loc_per_file` is not `Inf`.

## Version 2026.12.26

- [`words_per_file()`](https://www.rwhite.no/org/reference/words_per_file.md)
  is new. It counts the authored words of `.Rmd`, `.qmd` and `.md`
  files, without code, formulas, tables, comments and references. It
  needs pandoc, which reads the files. The attribute `long_cells` lists
  each table cell with more than `max_cell_words` words.

## Version 2026.12.23

- Bug fix: [`path()`](https://www.rwhite.no/org/reference/path.md)
  replaces a run of three or more slashes with one slash.
  `path("folder//", "//file.txt")` returned `folder////file.txt`, and
  now returns `folder/file.txt`.
- The introduction vignette is new. It builds and runs a small project,
  so its code is tested.

## Version 2026.12.22

- No change in the results of
  [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md),
  [`set_results()`](https://www.rwhite.no/org/reference/set_results.md)
  or
  [`move_directory()`](https://www.rwhite.no/org/reference/move_directory.md):
  four functions changed so that the lint gate passes without
  exemptions.
- [`move_directory()`](https://www.rwhite.no/org/reference/move_directory.md)
  now stops with a clear error when `overwrite_to` does not have length
  1.

## Version 2026.12.01

- [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md)
  has the new argument `packages_missing_ok`, a character vector of
  package names that may be missing on this computer. The
  missing-package check ignores them, and
  `install_missing_packages = TRUE` does not install them. Use it when
  only the computer with the real data has a package, for example `qs`.

## Version 2026.11.19

- [`sort_for_sourcing()`](https://www.rwhite.no/org/reference/sort_for_sourcing.md)
  is new and exported. It sorts file paths into the order in which
  [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md)
  sources them, and
  [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md)
  calls it. The sourcing order does not change.

## Version 2026.11.18

- [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md)
  sources the .R files in each folder in one fixed order, and the locale
  no longer changes it. The names compare character by character with
  case ignored: punctuation first (`_` before `-` before `.`), then
  digits, then letters. On a tie, lower case comes first.
  [`?initialize_project`](https://www.rwhite.no/org/reference/initialize_project.md)
  gives the full rule.
- **This changes the sourcing order for a project that runs under a
  locale other than `en_US.UTF-8`**, for example `C`. Under `C`,
  `get_data.R` came before `get_data_2020.R`, and `SaveA4.r` before
  `clean_data.r`. Now `get_data_2020.R` and `clean_data.r` come first,
  as under `en_US.UTF-8`. In the 60 project folders measured on
  2026-11-16, the new order equals the `en_US.UTF-8` order.
- A file name with a character outside ASCII, for example `e` with an
  accent, now comes after every ASCII name, in the order of its UTF-8
  bytes. Under `en_US.UTF-8` such a name came beside its unaccented
  letter, so its place changes there too.
- Bug fix:
  [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md)
  sourced nothing when `home` started with `./`, for example `"."` or
  `"./analysis"`.
  [`ls_files()`](https://www.rwhite.no/org/reference/ls_files.md) turned
  `"./x"` into `"<working directory>x"`, without the `/`. The
  `max_loc_per_file` check saw no files for the same reason. A `home` of
  `"."`, `"./x"` or `"./x/"` now sources the same files as the absolute
  path. A `home` that starts with `~` already did, and a test now covers
  it. [`ls_files()`](https://www.rwhite.no/org/reference/ls_files.md)
  gives the same result as before for an absolute path.

## Version 2026.11.17

- The code passes the lint gate of the shared CI workflow, and behaviour
  does not change. The only change is that these five messages no longer
  show the call that raised them:
  - [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md)
    and
    [`set_results()`](https://www.rwhite.no/org/reference/set_results.md),
    the error “Multiple folders provided to results, but none exist”,
    and the same error for each other folder.
  - [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md),
    the warning “Folder … does not exist. Creating it now.”.
  - [`set_results()`](https://www.rwhite.no/org/reference/set_results.md),
    the error “not initialized”.
  - [`move_directory()`](https://www.rwhite.no/org/reference/move_directory.md),
    the error “… already exists.”.
  - [`move_directory()`](https://www.rwhite.no/org/reference/move_directory.md),
    the error “… doesn’t exist/isn’t a directory”.

## Version 2026.11.16

### A named results folder instead of a dated one

- [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md)
  takes `results_subfolder`, for example `"v01"` or `"null/sim_0003"`.
  `results_today` is then `<results>/<results_subfolder>/`, and
  [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md)
  creates no folder with today’s date.
- The default, `NULL`, keeps the folder with today’s date.
- A `results_subfolder` is one or more folder names joined by `/`. A
  folder name holds letters, digits, `.`, `_` and `-`.
  [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md)
  stops on any other value, on `..`, on a leading or trailing `/`, and
  when `results` is missing.
- [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md)
  stops if it cannot create the named folder.
- The clean-up of empty dated folders keeps the named folder, also when
  its name holds a date.

## Version 2026.8.20

### A file-length limit for analysis projects

- [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md)
  takes `max_loc_per_file`. It stops with an error naming every .R file
  that holds more code lines than the limit. The check runs before the
  package check and before sourcing, so an oversized file stops the
  project without installing or running anything first. The default is
  `Inf`, which checks nothing. The argument otherwise takes one whole
  number of zero or more, and rejects anything else.
- [`loc_per_file()`](https://www.rwhite.no/org/reference/loc_per_file.md)
  is new and exported. It counts the code lines in each file you give
  it. A code line is a physical line that is neither blank nor entirely
  a comment.
- The R parser identifies the comments, not a regular expression. A
  regular expression skips a line inside a string that starts with `#`,
  and it cannot separate a comment that follows code from a comment that
  fills the line. Measured across the 237 R files of the package fleet,
  the two approaches disagree on 11 of them. The largest gap is 203
  lines, in a file that embeds an R template as a single string.

### Bug fix: `path()` deparsed a multi-element component into the path

- [`path()`](https://www.rwhite.no/org/reference/path.md) passed its
  `...` to [`paste0()`](https://rdrr.io/r/base/paste.html) as a single
  list. [`paste0()`](https://rdrr.io/r/base/paste.html) coerces a list
  with [`as.character()`](https://rdrr.io/r/base/character.html), which
  deparses each element, so `path("home/", c("x", "y"))` returned the
  one string `home/c("x", "y")`.
- [`path()`](https://www.rwhite.no/org/reference/path.md) now recycles
  its components against each other, the way
  [`file.path()`](https://rdrr.io/r/base/file.path.html) does.
  `path("home", c("a.csv", "b.csv"))` returns two paths. A component of
  length zero gives `character(0)`, rather than a path with an empty
  segment.
- The documented return value was already “a character vector”, so this
  makes the function match its own documentation.
- **This changes behaviour for any caller that passed a multi-element
  component** and did not notice. Such a call previously produced a path
  containing R syntax, which no file or folder matches.

### Bug fix: a project with several source folders was never checked

- [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md)
  built its list of source folders with one
  `path(home, folders_to_be_sourced)` call, so it hit the defect above.
  Every check reading that list saw nothing whenever
  `folders_to_be_sourced` held more than one folder. That silently
  disabled
  [`check_missing_packages()`](https://www.rwhite.no/org/reference/check_missing_packages.md).
- Sourcing was never affected.
  [`source_to_environment()`](https://www.rwhite.no/org/reference/source_to_environment.md)
  loops over the folders and calls
  [`path()`](https://www.rwhite.no/org/reference/path.md) once per
  folder.
- **This changes behaviour for a project with several source folders**,
  even at the default `max_loc_per_file = Inf`. Such a project was never
  checked for missing packages, and now it is. It can therefore stop, or
  install a package, where earlier versions did neither.

### Bug fix: files without a .R extension were sourced

- [`source_to_environment()`](https://www.rwhite.no/org/reference/source_to_environment.md)
  selected files with the pattern `"*.[rR]$"`. A leading `*` has nothing
  to repeat, so the pattern matches any name ending in `r` or `R`, not
  only an extension. `helper`, `fooR` and `READMER` all matched, and
  [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md)
  sourced them.
- The pattern is now `"\\.[rR]$"` in
  [`source_to_environment()`](https://www.rwhite.no/org/reference/source_to_environment.md)
  and in the new `max_loc_per_file` check, which have to agree about
  which files they cover.
- **This changes behaviour for a project holding an extensionless file
  whose name ends in `r` or `R`** inside a sourced folder. Such a file
  was sourced before and is not sourced now.

### Documentation

- The package now generates its documentation with roxygen2 8.0.0.
  `DESCRIPTION` carries `Config/roxygen2/version` in place of
  `RoxygenNote`.
- `docs` and `data-raw` are in `.Rbuildignore`. `R CMD check` reported
  both as non-standard top-level files, and reported the generated font
  filenames under `docs/deps` as non-portable paths.

## Version 2026.8.6

### Licensing

- `DESCRIPTION` `Authors@R` now declares **Richard Aubrey White** as the
  copyright holder, with `role = "cph"`. It declared none at all, and
  neither did any other package in the fleet. Nothing in `R CMD check`
  reports that.
- The copyright year is now 2026. It read 2025.
- `CLAUDE.md` now carries a Licensing section, so the year gets checked
  rather than silently ageing.

### Corrections

- The 2026.8.3 entry described the
  [`set_results()`](https://www.rwhite.no/org/reference/set_results.md)
  bug wrongly, on three counts.
  [`is.na()`](https://rdrr.io/r/base/NA.html) on an environment returns
  `logical(0)`, not `FALSE`. The surrounding `if` then stopped on a
  zero-length condition, so the environment never reached
  [`dir.exists()`](https://rdrr.io/r/base/files2.html). The message was
  “argument is of length zero”, not “invalid filename argument”.
  [`dir.exists()`](https://rdrr.io/r/base/files2.html) does give the
  latter when it is called directly, which is where the string came
  from, but that path never ran. The entry is corrected.
- The same entry said multi-element character paths remain unsupported.
  They work.
  [`set_results()`](https://www.rwhite.no/org/reference/set_results.md)
  given two paths where only the second exists returns `NULL` and
  selects that one. It errors only when none of them exists. The
  sentence is removed.
- [`ls_files()`](https://www.rwhite.no/org/reference/ls_files.md) was
  titled “List files and directories recursively”. It does not recurse:
  it calls [`list.files()`](https://rdrr.io/r/base/list.files.html)
  without `recursive = TRUE`. Given `top.R` and `sub/deep.R` it returns
  `sub` and `top.R`, and never finds `deep.R`.

### Documentation

- All roxygen prose in `R/`, plus `vignettes/org.Rmd`, `README.md` and
  `index.md`, now follows ASD-STE100 (Simplified Technical English).
  Every sentence in those files runs to 25 words or fewer. The change
  splits long sentences, prefers the active voice, and marks requirement
  levels with RFC-2119 keywords. No behaviour changed.
- Seven roxygen readings ran over 25 words and every one was a splitter
  merge, not a long sentence. The fields carried no terminal
  punctuation, so a sentence splitter ran through `@param` into
  `@return` and on into the next block’s title. The longest such reading
  was 65 words; its longest real component was
  22. Adding the missing full stops fixed the grammar and the
      measurement.

## Version 2026.8.3

- Fixed
  [`set_results()`](https://www.rwhite.no/org/reference/set_results.md),
  which failed with “argument is of length zero” whenever it was called
  after
  [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md).
  [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md)
  stores the sourcing environment in `org::project$env`. The
  folder-creation loop applied
  [`is.na()`](https://rdrr.io/r/base/NA.html) to that environment. On an
  environment [`is.na()`](https://rdrr.io/r/base/NA.html) returns
  `logical(0)`, with a warning, rather than `FALSE`. The surrounding
  `if` then received a zero-length condition and stopped. Non-character
  entries are now skipped.

- Added runnable examples to `project` and
  [`set_results()`](https://www.rwhite.no/org/reference/set_results.md),
  which previously had none.

- Replaced the `\dontrun{}` examples on
  [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md),
  [`move_directory()`](https://www.rwhite.no/org/reference/move_directory.md),
  and
  [`write_text()`](https://www.rwhite.no/org/reference/write_text.md)
  with examples that run against
  [`tempdir()`](https://rdrr.io/r/base/tempfile.html).

- Added `@family` cross-links (project setup; file utilities) and a
  `@seealso` pointing at
  [`vignette("org")`](https://www.rwhite.no/org/articles/org.md) to all
  seven exported objects.

- Added `index.md`, `pkgdown/`, and `Rplots.pdf` to `.Rbuildignore`. \#
  Version 2026.4.9

- Added `install_missing_packages` argument to
  [`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md).
  Scans `folders_to_be_sourced` for
  [`library()`](https://rdrr.io/r/base/library.html),
  [`require()`](https://rdrr.io/r/base/library.html), and `pkg::` usage.
  Errors on missing packages by default; set
  `install_missing_packages = TRUE` to auto-install via `pak` (falls
  back to
  [`install.packages()`](https://rdrr.io/r/utils/install.packages.html)).

- Removed `package_installed()`.

- Removed `create_project_quarto_internal_results()` and
  `create_project_quarto_external_results()`.

## Version 2025.6.24

- Improved roxygen2 documentation formatting, grammar, and clarity
  across all exported functions.
- Enhanced parameter descriptions with better punctuation and
  consistency.
- Updated function titles to be more concise and direct.
- Significantly expanded and improved the package vignette with:
  - Enhanced introduction explaining why to use `org`
  - Installation instructions for CRAN and GitHub
  - Quick start section for new users
  - Team collaboration examples showing multiple path usage
  - Comprehensive function reference organized by category
  - Common workflows and practical examples
  - Cross-platform path construction guidance
  - Troubleshooting section with solutions to common issues
  - Better formatting and organization throughout

## Version 2025.3.10

- `package_installed` can now install packages if missing.

## Version 2024.6.5

CRAN release: 2024-06-04

- Fixed an error with org::initialize_project where “//” at the start of
  a path will be removed.

## Version 2022.12.28

- Inclusion of `create_project_quarto` that provides an example project
  of how to use `org` with [quarto](https://quarto.org/).
- Inclusion of file utility functions, such as `ls_files`,
  `move_file_or_dir`, `path`.
- Inclusion of utility function `package_installed`.

## Version 2022.7.21

CRAN release: 2022-07-20

- Reduction of exports to: initialize_project, set_results, write_text.
- initialize_project now takes in `env` as an argument (the environment
  into which the functions will be sourced).

## Version 2020.2.17

Introduction of: - write_text - initialize_project - set_results -
org::project

Depreciation of: - AllowFileManipulationFromInitialiseProject -
InitialiseProject - PROJ - set_shared

## Version 2019.4.2

CRAN release: 2019-04-02

- Allows for multiple code folders to be sourced using the argument
  `folders_to_be_sourced` (previously this was hardcoded as a folder
  called `code`)

## Version 2019.3.5

- Removal of stringr and lubridate dependencies

## Version 2019.2.21

CRAN release: 2019-03-06

- Submission to CRAN
- Includes functions `AllowFileManipulationFromInitialiseProject` and
  `InitialiseProject`
