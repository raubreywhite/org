# Count the authored words in text files

`words_per_file()` calls
[`checkit::words_per_file()`](https://www.rwhite.no/checkit/reference/words_per_file.html),
whose help page tells what counts. It counts the words that an author
wrote in each R Markdown, Quarto or Markdown file. It also lists the
table cells with too many words.

## Usage

``` r
words_per_file(paths, max_cell_words = 30L)
```

## Arguments

- paths:

  A character vector of paths to `.Rmd`, `.qmd` or `.md` files. The
  function reads each file as UTF-8.

- max_cell_words:

  The number of words that a table cell may hold. A cell with more words
  is listed in the attribute `long_cells`. One whole number that is zero
  or more, or `Inf`.

## Value

A named integer vector, one element per path. Each name is the path, and
each value is the number of authored words in that file.

The attribute `long_cells` is a data.frame with one row per table cell
that holds more than `max_cell_words` words. It has no rows when there
is no such cell. Its columns are:

- `file`: the path of the file.

- `words`: the number of words in the cell.

- `text`: the first ten words of the cell, as pandoc read them. Search
  the file for a few of them to find the cell. The file can hold markup
  between them.

## Details

The function needs the package checkit and the program pandoc. Install
checkit with `pak::pak("raubreywhite/checkit")`.

## See also

[`loc_per_file()`](https://www.rwhite.no/org/reference/loc_per_file.md),
which counts the code lines in R files.

Other file utilities:
[`loc_per_file()`](https://www.rwhite.no/org/reference/loc_per_file.md),
[`ls_files()`](https://www.rwhite.no/org/reference/ls_files.md),
[`move_directory()`](https://www.rwhite.no/org/reference/move_directory.md),
[`path()`](https://www.rwhite.no/org/reference/path.md),
[`write_text()`](https://www.rwhite.no/org/reference/write_text.md)

## Examples

``` r
f <- file.path(tempdir(), "org_words_example.Rmd")
writeLines(c(
  "# Two words",
  "",
  "Four words and `code`.",
  "",
  "```{r}",
  "x <- 'code in a fence does not count'",
  "```",
  "",
  "| Header | Other header |",
  "|---|---|",
  "| a cell | a cell with five words |"
), f)

org::words_per_file(f) # 6
#> /tmp/Rtmp4Ui35g/org_words_example.Rmd 
#>                                     6 
#> attr(,"long_cells")
#> [1] file  words text 
#> <0 rows> (or 0-length row.names)

# The table cells with more than four words
attr(org::words_per_file(f, max_cell_words = 4), "long_cells")
#>                                    file words                   text
#> 1 /tmp/Rtmp4Ui35g/org_words_example.Rmd     5 a cell with five words

unlink(f)
```
