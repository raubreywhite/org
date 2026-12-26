# List the files and directories directly inside a folder

`ls_files()` is equivalent to the Unix `ls` command, and it works across
platforms. It can list files and directories that match a regular
expression pattern.

## Usage

``` r
ls_files(path = ".", regexp = NULL)
```

## Arguments

- path:

  A character vector of one or more paths to search. A relative path,
  for example `"."` or `"./x"`, is relative to the working directory.

- regexp:

  A regular expression pattern to filter files and directories.

## Value

A character vector of file and directory paths.

## Details

`ls_files()`:

- Handles both single and multiple paths.

- Supports regular expression filtering.

- Removes system-specific directories (e.g., @eaDir).

- Returns full paths.

## See also

[`vignette("org")`](https://www.rwhite.no/org/articles/org.md), whose
"When a function is missing" section uses this function to check which
files a project will source.

Other file utilities:
[`loc_per_file()`](https://www.rwhite.no/org/reference/loc_per_file.md),
[`move_directory()`](https://www.rwhite.no/org/reference/move_directory.md),
[`path()`](https://www.rwhite.no/org/reference/path.md),
[`words_per_file()`](https://www.rwhite.no/org/reference/words_per_file.md),
[`write_text()`](https://www.rwhite.no/org/reference/write_text.md)

## Examples

``` r
home <- file.path(tempdir(), "org_ls_files_example")
dir.create(file.path(home, "R"), recursive = TRUE)
file.create(file.path(home, c("Run.R", "notes.txt", "R/table_1.R")))
#> [1] TRUE TRUE TRUE

# List all files and folders in one folder
basename(org::ls_files(home))
#> [1] "R"         "Run.R"     "notes.txt"

# List only R files
basename(org::ls_files(home, regexp = "\\.R$"))
#> [1] "Run.R"

# List files in several folders
org::ls_files(c(home, file.path(home, "R")), regexp = "\\.R$")
#> [1] "/tmp/RtmpnUBg8A/org_ls_files_example/Run.R"      
#> [2] "/tmp/RtmpnUBg8A/org_ls_files_example/R/table_1.R"

unlink(home, recursive = TRUE)
```
