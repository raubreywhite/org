# Count the code lines in R files

`loc_per_file()` calls
[`checkit::loc_per_file()`](https://www.rwhite.no/checkit/reference/loc_per_file.html),
whose help page gives the rules of the count. A code line is a line that
is neither blank nor entirely a comment.

## Usage

``` r
loc_per_file(paths)
```

## Arguments

- paths:

  A character vector of paths to R files.

## Value

A named integer vector, one element per path. Each name is the path, and
each value is the number of code lines in that file.

## Details

The function needs the package checkit. Install it with
`pak::pak("raubreywhite/checkit")`.

## See also

[`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md),
whose `max_loc_per_file` argument uses this function to stop a project
that holds a file above the limit.

Other file utilities:
[`ls_files()`](https://www.rwhite.no/org/reference/ls_files.md),
[`move_directory()`](https://www.rwhite.no/org/reference/move_directory.md),
[`path()`](https://www.rwhite.no/org/reference/path.md),
[`words_per_file()`](https://www.rwhite.no/org/reference/words_per_file.md),
[`write_text()`](https://www.rwhite.no/org/reference/write_text.md)

## Examples

``` r
f <- file.path(tempdir(), "org_loc_example.R")
writeLines(c(
  "# a comment, which does not count",
  "",
  "x <- 1 # a trailing comment, so the line counts",
  "y <- 2"
), f)

org::loc_per_file(f) # 2
#> /tmp/Rtmp4Ui35g/org_loc_example.R 
#>                                 2 

unlink(f)
```
