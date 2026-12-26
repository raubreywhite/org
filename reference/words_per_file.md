# Count the authored words in text files

`words_per_file()` counts the words that an author wrote in each R
Markdown, Quarto or Markdown file. It also lists the table cells that
hold too many words.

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

pandoc reads each file as Markdown, and the function counts the words of
what pandoc read. A word is a run of characters without white space that
holds a letter or a digit. A no-break space is white space.

These parts count:

- headings, paragraphs, lists, quotations and footnotes. The marker of a
  list item or footnote does not count.

- the text of links that is not the address itself, and the captions of
  images and tables.

- text inside `<div>` and other blocks that are not a table.

- inline code: one word for each run without white space.

These parts do not count:

- the YAML header, code blocks and chunks, and the values of inline `r`
  code.

- formulas, HTML comments, HTML tags and link targets.

- the cells of tables. The attribute `long_cells` lists the long ones.

- a section with the heading "References" or "Bibliography", up to the
  next heading of its level or higher. The section also ends with the
  quotation, list item, footnote, cell or `<div>` that holds its
  heading.

A code fence or a comment without an end is ordinary text to pandoc, so
its words count.

The function needs pandoc. It uses the first one that it finds: on the
search path, in the folder `RSTUDIO_PANDOC`, or in Quarto. It stops when
there is no pandoc, when pandoc cannot read a file, and when a file is
not UTF-8.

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
#> /tmp/RtmpnUBg8A/org_words_example.Rmd 
#>                                     6 
#> attr(,"long_cells")
#> [1] file  words text 
#> <0 rows> (or 0-length row.names)

# The table cells with more than four words
attr(org::words_per_file(f, max_cell_words = 4), "long_cells")
#>                                    file words                   text
#> 1 /tmp/RtmpnUBg8A/org_words_example.Rmd     5 a cell with five words

unlink(f)
```
