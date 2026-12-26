context("words")

# Every expected count below is worked out by hand. The comment above an
# expectation shows the sum, one term for each piece of text that counts.

write_words <- function(lines) {
  f <- tempfile("org_words_", fileext = ".Rmd")
  writeLines(enc2utf8(lines), f, useBytes = TRUE)
  return(f)
}

total <- function(...) {
  f <- write_words(c(...))
  on.exit(unlink(f))
  return(as.integer(org::words_per_file(f)))
}

long_cells <- function(..., max_cell_words = 0) {
  f <- write_words(c(...))
  on.exit(unlink(f))
  counts <- org::words_per_file(f, max_cell_words = max_cell_words)
  cells <- attr(counts, "long_cells")
  return(cells[, c("words", "text")])
}

cell_table <- function(words, text) {
  return(data.frame(
    words = as.integer(words),
    text = text,
    stringsAsFactors = FALSE
  ))
}

many_words <- function(n) {
  return(paste0("w", seq_len(n), collapse = " "))
}

# Ten words
plain <- "This plain paragraph of ten words must always be counted."

test_that("words_per_file is exported", {
  expect_true("words_per_file" %in% getNamespaceExports("org"))
})

# ---- the words ---------------------------------------------------------------

test_that("a word is a run without white space that holds a letter or a digit", {
  # one, two-three, 4 = 3; "-" and "&" hold no letter or digit
  expect_identical(total("one two-three - & 4"), 3L)
  # sm\u00f8r, \u00e5 = 2; the dash \u2014 holds no letter
  expect_identical(total("sm\u00f8r \u2014 \u00e5"), 2L)
})

test_that("a no-break space separates two words", {
  # a, b, c, d = 4
  expect_identical(total("a\u00a0b c&#160;d"), 4L)
})

test_that("headings and paragraphs count", {
  # A heading = 2, some text over = 3, two lines = 2; sum 7
  expect_identical(total("# A heading", "", "some text over", "two lines"), 7L)
})

test_that("lists count without their markers", {
  # The list has = 3, first item = 2; sum 5
  expect_identical(total("The list has", "", "- first item"), 5L)
  # second item = 2
  expect_identical(total("1. second item"), 2L)
  # A term = 2, its meaning = 2; sum 4
  expect_identical(total("A term", ":   its meaning"), 4L)
})

test_that("quotations and line blocks count", {
  # A quoted line = 3, first item = 2, second item here = 3; sum 8
  expect_identical(
    total("> A quoted line", ">", "> - first item", "> - second item here"),
    8L
  )
  # one two = 2, three = 1; sum 3
  expect_identical(total("| one two", "| three"), 3L)
})

test_that("footnotes count", {
  # A note. = 2, The footnote text. = 3; sum 5
  expect_identical(total("A note.[^1]", "", "[^1]: The footnote text."), 5L)
  # A note. = 2, in line = 2; sum 4
  expect_identical(total("A note.^[in line]"), 4L)
})

test_that("text in div blocks counts", {
  # Text in a block. = 4, after = 1; sum 5
  expect_identical(
    total("<div class='box'>", "Text in a block.", "</div>", "", "after"),
    5L
  )
  # in here = 2, after = 1; sum 3
  expect_identical(total("::: {.box}", "in here", ":::", "", "after"), 3L)
})

test_that("captions of figures and tables count once", {
  # A figure caption = 3
  expect_identical(total("![A figure caption](figure.png \"no\")"), 3L)
  # The = 1, small image = 2, here = 1; sum 4
  expect_identical(total("The ![small image](figure.png) here"), 4L)
  # A table caption = 3
  expect_identical(
    total("| - |", "|---|", "| - |", "", ": A table caption"),
    3L
  )
})

test_that("inline code counts one word for each run", {
  # Use = 1, f(x, y) = 2, now = 1; sum 4
  expect_identical(total("Use `f(x, y)` now"), 4L)
  # Over a line end: Use = 1, f(x, y) = 2, now = 1; sum 4
  expect_identical(total("Use `f(x,", "y)` now"), 4L)
  # Assign with = 2, then = 1, and x > y = 3; sum 6; `<-` holds no letter
  expect_identical(total("Assign with `<-` then", "and x > y"), 6L)
  # Write = 1, and = 1, now = 1; sum 3; the marks in the code open no comment
  expect_identical(total("Write `<!--` and `-->` now"), 3L)
})

test_that("a value of inline r code does not count", {
  # The = 1, rows = 1; sum 2
  expect_identical(total("The `r nrow(d) + 1` rows"), 2L)
  # `r` alone and `rx y` are code: The = 1, r = 1, rx y = 2; sum 4
  expect_identical(total("The `r` `rx y`"), 4L)
  # Escaped, it is text: `r = 1, n` = 1; sum 2
  expect_identical(total("\\`r n\\`"), 2L)
})

test_that("a value of inline {r} code does not count", {
  # The = 1, rows = 1; sum 2
  expect_identical(total("The `{r} nrow(d)` rows"), 2L)
})

test_that("the text of a link counts, and its target does not", {
  # See = 1, the page = 2; sum 3
  expect_identical(total("See [the page](https://a.no/b_(c) \"A title\")."), 3L)
  # Guide = 1. The labels compare without case, also in a formula.
  expect_identical(
    total("[Guide][project home $A$]", "", "[project home $a$]: u"),
    1L
  )
  # No such label: Read = 1, [Guide][project = 1, home] = 1; sum 3
  expect_identical(total("Read [Guide][project home]"), 3L)
})

test_that("an address in angle brackets does not count", {
  # See = 1, now = 1; sum 2
  expect_identical(total("See <https://a.no> now"), 2L)
  # Write = 1, now = 1; sum 2
  expect_identical(total("Write <a@b.no> now"), 2L)
  # The class decides nothing: Read the guide = 3
  expect_identical(total("[Read the guide](guide.html){.uri}"), 3L)
  expect_identical(total("[Read the guide](mailto:a@b.no){.email}"), 3L)
})

# ---- the parts that do not count ----------------------------------------------

test_that("the YAML header does not count", {
  # Two words = 2. A header that ends with dots cannot be a table.
  expect_identical(
    total("---", "abstract: Some long prose", "...", "", "Two words"),
    2L
  )
  # Two words = 2
  expect_identical(
    total("---", "title: A long title", "---", "", "Two words"),
    2L
  )
  # The title is no cell of a table between two rules.
  expect_identical(
    long_cells("---", "title: A long title", "---", "", "Two words"),
    cell_table(integer(), character())
  )
  # After a byte order mark: text = 1
  expect_identical(total("\ufeff---", "title: no", "---", "text"), 1L)
})

test_that("a fence does not count", {
  # before = 1, after = 1; sum 2
  expect_identical(total("before", "", "~~~", "code one", "~~~", "after"), 2L)
  # A shorter fence does not close it: before = 1, after = 1; sum 2
  expect_identical(
    total("before", "````md", "```", "code", "```", "````", "after"),
    2L
  )
  # In a list: an item = 2
  expect_identical(total("1. an item", "   ```r", "   code", "   ```"), 2L)
})

test_that("a chunk does not count, with any chunk options", {
  # before = 1, after = 1; sum 2
  chunk <- function(header, before = "") {
    return(total(
      # A quotation needs a blank line above it.
      c("before", if (nzchar(before)) ""),
      paste0(before, header),
      paste0(before, "#| label: a-label"),
      before,
      paste0(before, "x <- 1"),
      paste0(before, "```"),
      "",
      "after"
    ))
  }
  expect_identical(chunk("```{r}"), 2L)
  expect_identical(chunk("```{r a-label, fig.cap = 'A {caption}'}"), 2L)
  expect_identical(chunk("``` {cat, engine.opts = list(lang = \"r\")} "), 2L)
  expect_identical(chunk("```{r, echo = FALSE}", "> "), 2L)
})

test_that("a chunk header without an end is text with all its words", {
  # ```{r = 1, setup, = 1, echo = 1, FALSE} = 1, code = 1; sum 5
  expect_identical(total("```{r setup, echo = FALSE}", "", "code"), 5L)
  # A complete chunk before it does not count, and the header still does: sum 5
  expect_identical(
    total(
      c("```{r, eval = TRUE}", "x", "", "y z", "```", ""),
      c("```{r setup, echo = FALSE}", "", "code")
    ),
    5L
  )
})

test_that("a tab before a fence hides no paragraph", {
  # The paragraph = 10. The tab makes each fence indented code.
  expect_identical(total("\t```", "", plain, "", "\t```"), 10L)
})

test_that("a fence or a comment without an end is text", {
  # text = 1, ```r = 1, code = 1; sum 3
  expect_identical(total("text", "", "```r", "code"), 3L)
  # text = 1, more = 1, text = 1, end = 1; sum 4
  expect_identical(total("text", "", "more <!-- text", "", "end"), 4L)
})

test_that("a formula does not count, and two prices do", {
  # before = 1, after = 1; sum 2
  expect_identical(total("before", "$$", "a = b + c", "$$", "after"), 2L)
  # The value = 2, is small = 2; sum 4
  expect_identical(total("The value $P(A | B)$ is small"), 4L)
  # It costs $5 or $10 today = 6
  expect_identical(total("It costs $5 or $10 today"), 6L)
})

test_that("an HTML comment does not count, also over several lines", {
  # one two = 2, three = 1; sum 3
  expect_identical(
    total("one <!-- hidden --> two", "", "<!-- no", "", "no -->", "", "three"),
    3L
  )
  # A tag in a comment opens no table: the paragraph = 10, <table> = 0
  expect_identical(total("<!-- <table> -->", "", plain, "", "</table>"), 10L)
})

test_that("a tag does not count, and does not join two words", {
  # A = 1, bold = 1, word = 1; sum 3
  expect_identical(total("A <span class='a b'>bold</span> word"), 3L)
  # A = 1, word = 1; sum 2
  expect_identical(total("A <i title='no no'>word</i>"), 2L)
  # one = 1, two = 1; sum 2
  expect_identical(total("one<br>two"), 2L)
  # Escaped, it is text: The \<b> tag = 3
  expect_identical(total("The \\<b> tag"), 3L)
})

test_that("a tag inside a word does not split it", {
  # H2O = 1, x<!-- -->y = 1; sum 2
  expect_identical(total("H<sub>2</sub>O x<!-- no -->y"), 2L)
})

# ---- References ---------------------------------------------------------------

test_that("a References section does not count, and the next section does", {
  # Text here = 2, Next = 1, more text = 2; sum 5
  expect_identical(
    total(
      "Text here",
      "",
      "## References",
      "",
      "White R. A paper.",
      "",
      "## Next",
      "",
      "more text"
    ),
    5L
  )
  # A higher level ends the section too: Next = 1
  expect_identical(total("## References {#refs}", "", "a", "", "# Next"), 1L)
})

test_that("a lower heading does not end a References section", {
  # Next = 1
  expect_identical(
    total("# References", "", "## Data", "", "a set", "", "# Next"),
    1L
  )
})

test_that("a Bibliography section works the same", {
  # Next = 1
  expect_identical(
    total("Bibliography", "----", "", "a paper", "", "Next", "===="),
    1L
  )
})

test_that("only the exact heading opens a References section", {
  # Reference tables = 2, References used = 2, some text = 2; sum 6
  expect_identical(
    total("# Reference tables", "", "# References used", "", "some text"),
    6L
  )
})

test_that("a heading in a div ends a References section for good", {
  # Next = 1, the paragraph = 10; sum 11
  expect_identical(
    total("# References", "", "<div>", "", "# Next", "", "</div>", "", plain),
    11L
  )
})

# A heading that closes the outer section, and one that opens another section.
inner <- c("# Next", "", "# Bibliography", "", "no")

test_that("a References section ends with its div", {
  # Next = 1, the paragraph = 10; sum 11
  expect_identical(
    total("# References", "", "::: {.box}", "", inner, "", ":::", "", plain),
    11L
  )
  # Without an outer section: Next = 1, the paragraph = 10; sum 11
  expect_identical(total("::: {.box}", "", inner, "", ":::", "", plain), 11L)
})

test_that("a References section ends with its quotation", {
  # Next = 1, the paragraph = 10; sum 11
  expect_identical(
    total("# References", "", paste(">", inner), "", plain),
    11L
  )
})

test_that("a References section ends with its list item", {
  # Next = 1, item two = 2, the paragraph = 10; sum 13
  item <- c(paste(c("-", rep(" ", 4)), inner), "- item two", "", "<!-- -->", "")
  expect_identical(total("# References", "", item, plain), 13L)
})

test_that("a References section ends with its footnote", {
  # Text = 1, Next = 1, goes on = 2, the paragraph = 10; sum 14
  note <- c("[^1]:", paste("   ", inner))
  expect_identical(total("Text[^1] goes on", "", plain, "", note), 14L)
})

# ---- tables -------------------------------------------------------------------

test_that("the cells of a pipe table are listed and do not count", {
  # before = 1, after = 1; sum 2
  pipe <- c("before", "", "| a | b c |", "|:--|--:|", "| d | e |", "", "after")
  expect_identical(total(pipe), 2L)
  expect_identical(
    long_cells(pipe),
    cell_table(c(1, 2, 1, 1), c("a", "b c", "d", "e"))
  )
})

test_that("a cell of 30 words passes and a cell of 31 words is listed", {
  rows <- c("| a | b |", "|---|---|")
  thirty <- paste("|", many_words(30), "| x |")
  thirty_one <- paste("| x | y", many_words(30), "|")
  # The first ten words are the text.
  expect_identical(
    long_cells(rows, thirty, thirty_one, max_cell_words = 30L),
    cell_table(31, "y w1 w2 w3 w4 w5 w6 w7 w8 w9")
  )
  f <- write_words(c(rows, thirty, thirty_one))
  on.exit(unlink(f))
  expect_identical(nrow(attr(org::words_per_file(f), "long_cells")), 1L)
})

test_that("the rules for words hold inside a cell", {
  # see = 1, text = 1, f(x, y) = 2, bold = 1, a | b = 2, `c | d` = 2; sum 9.
  expect_identical(
    long_cells(
      "| h |",
      "|---|",
      paste(
        "| see [text](a.html) `f(x, y)` <b>bold</b> a \\| b `c | d`",
        "$a + b$ <!-- no --> |"
      ),
      max_cell_words = 1
    ),
    cell_table(9, "see text f(x, y) bold a b c d")
  )
})

html_table <- c(
  "before",
  "",
  "<table class='x'>",
  "<caption>The caption</caption>",
  "<tr><th>head</th></tr>",
  "<tr>",
  "<td style='a: b'>",
  "one *two*",
  "",
  "three `x&y` &amp;</td><td>five</td>",
  "</tr>",
  "</table>",
  "after"
)

test_that("the cells of an HTML table are listed and do not count", {
  # before = 1, The caption = 2, after = 1; sum 4
  expect_identical(total(html_table), 4L)
  # head = 1; one two three x&y = 4; five = 1
  expect_identical(
    long_cells(html_table),
    cell_table(c(1, 4, 1), c("head", "one two three x&y", "five"))
  )
})

test_that("a table in a cell of an HTML table is read too", {
  nested <- c(
    "<table><tr><td>a",
    "<table><tr><td>b b</td></tr></table>",
    "c</td></tr></table>",
    "after"
  )
  # after = 1
  expect_identical(total(nested), 1L)
  expect_identical(long_cells(nested)$words, c(2L, 2L))
  # A pipe table in an HTML cell
  pipe <- c(
    "<table><tr><td>",
    "",
    "| a |",
    "|---|",
    "| b |",
    "",
    "</td></tr></table>"
  )
  expect_identical(long_cells(pipe)$text, c("a", "b"))
})

test_that("each part of an HTML table holds cells", {
  parts <- c(
    "<table><thead><tr><th>a</th></tr></thead>",
    "<tbody><tr><th>b</th></tr><tr><td>c</td></tr></tbody>",
    "<tbody><tr><td>d</td></tr></tbody>",
    "<tfoot><tr><td>e</td></tr></tfoot></table>"
  )
  expect_identical(total(parts), 0L)
  expect_identical(long_cells(parts)$text, c("a", "b", "c", "d", "e"))
})

test_that("a <table> without an end or without cells hides nothing", {
  # a = 1, the paragraph = 10; sum 11
  expect_identical(total("<table><tr><td>a</td></tr>", "", plain), 11L)
  # The cell stays open: the paragraph = 10
  expect_identical(total("<table><tr><td>", "", plain), 10L)
  # The heading ends the References section: Next = 1, prose here = 2; sum 3
  expect_identical(
    total(
      c("# References", "", "<table>", "", "# Next", "", "prose here", ""),
      "</table>"
    ),
    3L
  )
  # Write to start = 3, the paragraph = 10, Write to end = 3; sum 16
  expect_identical(
    total("Write <table> to start", "", plain, "", "Write </table> to end"),
    16L
  )
  # Escaped, it is text: Write \<table> = 2, 10, Write \</table> = 2; sum 14
  expect_identical(
    total("Write \\<table>", "", plain, "", "Write \\</table>"),
    14L
  )
})

test_that("text that the HTML reader of pandoc drops counts", {
  # a = 1, x y = 2; sum 3. The reader drops <head> and its text.
  expect_identical(
    total("<table><tr><td>a <head>x y</head></td></tr></table>"),
    3L
  )
})

test_that("a table begins at <table>, and not at another tag", {
  # The heading below </td> opens a References section: sum 0
  expect_identical(
    total(
      c("</td>", "", "# References", "", "no words", ""),
      "<table><tr><td>a</td></tr></table>"
    ),
    0L
  )
})

test_that("a tag in a comment opens no table", {
  expect_identical(
    long_cells("<table><!-- <table> --><tr><td>a</td></tr></table>")$text,
    "a"
  )
})

test_that("a <table> with text between its cells is no table", {
  # loose text = 2, a = 1; sum 3
  expect_identical(
    total("<table><tr>loose text<td>a</td></tr></table>"),
    3L
  )
})

test_that("a grid table is a table as any other", {
  grid <- c("+-----+-----+", "| a   | b c |", "+=====+=====+", "| d   | e   |")
  grid <- c(grid, "+-----+-----+")
  expect_identical(total(grid), 0L)
  expect_identical(long_cells(grid)$text, c("a", "b c", "d", "e"))
})

test_that("a References section ends with its cell", {
  # The first cell holds two words = 2, and the last holds Next = 1.
  grid <- c(
    "+-----------+----------------+",
    "| two words | # Next         |",
    "|           |                |",
    "|           | # Bibliography |",
    "|           |                |",
    "|           | no             |",
    "+-----------+----------------+"
  )
  expect_identical(long_cells(grid)$text, c("two words", "Next"))
  # The paragraph = 10
  expect_identical(total(grid, "", plain), 10L)
})

test_that("a long cell in a References section is listed", {
  expect_identical(
    long_cells("# References", "", "| a b |", "|---|", "| c |"),
    cell_table(c(2, 1), c("a b", "c"))
  )
})

test_that("a References section goes on to the end of its HTML cell", {
  # The first cell holds Two words = 2, and nothing of the section. The second
  # holds next = 1. The paragraph below the table = 10.
  html <- c(
    "<table><tr><td>",
    "",
    "Two words",
    "",
    "# References",
    "",
    "These words must remain excluded.",
    "",
    "<p>These too</p>",
    "",
    "</td><td>next</td></tr></table>"
  )
  expect_identical(long_cells(html)$text, c("Two words", "next"))
  expect_identical(total(html, "", plain), 10L)
})

test_that("a References section goes on after a table in its HTML cell", {
  # The outer cell holds a = 1. The inner cell b is listed. c does not count.
  html <- c(
    "<table><tr><td>a",
    "",
    "# References",
    "",
    "<table><tr><td>b</td></tr></table>",
    "",
    "c",
    "",
    "</td></tr></table>"
  )
  expect_identical(long_cells(html)$text, c("a", "b"))
  expect_identical(total(html), 0L)
})

test_that("a raw heading in an HTML cell is text of the cell", {
  expect_identical(
    long_cells("<table><tr><td><h3>a b</h3> c</td></tr></table>")$text,
    "a b c"
  )
})

test_that("the text of a cell stays as the author wrote it", {
  expect_identical(long_cells("| a--b \"c\" |", "|---|")$text, "a--b \"c\"")
})

test_that("the text of a cell keeps the words of inline code", {
  expect_identical(
    long_cells("| Example |", "|---|", "| `<div>` |"),
    cell_table(c(1, 1), c("Example", "<div>"))
  )
})

# ---- no paragraph is lost -----------------------------------------------------

test_that("no plain paragraph is lost between two odd pieces of text", {
  places <- list(
    list("Use $$ for a formula.", "Close it with $$ again."),
    list("Pay $5", "or 6$ now"),
    list("``` opens a fence", "``` closes it"),
    list("a ` b", "c ` d"),
    list("[a", "b](c)"),
    list("</table>", "<table>"),
    list(c("text", "~~~"), "text"),
    list(c("- a", "", "  # References"), "text"),
    list(c("text", "# References"), "text"),
    list("> <table><tr><td>", "</td></tr></table>"),
    list("- <table><tr><td>", "</td></tr></table>"),
    list("- ```", "```")
  )
  rises <- vapply(
    places,
    function(x) {
      return(total(x[[1]], "", plain, "", x[[2]]) - total(x[[1]], "", x[[2]]))
    },
    integer(1)
  )
  # Each count rises by the ten words of the paragraph.
  expect_identical(rises, rep(10L, length(places)))
})

# ---- the result, the file and pandoc ------------------------------------------

test_that("the result is a named integer vector with long_cells", {
  f <- write_words("one two")
  g <- write_words(c("| a |", "|---|", paste("|", many_words(31), "|")))
  on.exit(unlink(c(f, g)))
  counts <- org::words_per_file(c(f, g))
  # one two = 2; the table = 0
  expect_identical(as.integer(counts), c(2L, 0L))
  expect_type(counts, "integer")
  expect_identical(names(counts), c(f, g))
  expect_identical(
    attr(counts, "long_cells"),
    data.frame(
      file = g,
      words = 31L,
      text = "w1 w2 w3 w4 w5 w6 w7 w8 w9 w10",
      stringsAsFactors = FALSE
    )
  )
})

test_that("long_cells is a data.frame when it has no row", {
  no_rows <- data.frame(
    file = character(),
    words = integer(),
    text = character(),
    stringsAsFactors = FALSE
  )
  f <- write_words("one two")
  on.exit(unlink(f))
  expect_identical(attr(org::words_per_file(f), "long_cells"), no_rows)
  expect_identical(
    attr(org::words_per_file(character()), "long_cells"),
    no_rows
  )
})

test_that("an empty file has no words", {
  expect_identical(total(character()), 0L)
  expect_identical(total("", ""), 0L)
})

test_that("the count does not depend on the locale", {
  f <- write_words(c(
    "sm\u00f8r \u2014 \u00e5",
    "",
    "| \u00f8 \u00e6 |",
    "|---|"
  ))
  on.exit(unlink(f))
  # sm\u00f8r, \u00e5 = 2; one cell of 2 words
  out <- run_org_child(
    c(
      sprintf("x <- org::words_per_file(%s, max_cell_words = 1)", deparse(f)),
      "cells <- attr(x, 'long_cells')",
      "cat(x, cells$words, '\\n', file = out, append = TRUE)"
    ),
    loc = "C"
  )
  expect_identical(trimws(out[2]), "2 2")
})

test_that("a path that does not exist is an error that names it", {
  f <- tempfile("org_words_absent_", fileext = ".Rmd")
  expect_error(
    org::words_per_file(f),
    paste0("Cannot count the words in ", f, ", because there is no such file."),
    fixed = TRUE
  )
  expect_error(org::words_per_file(tempdir()), "no such file")
})

test_that("a line that is not UTF-8 is an error with the file and the line", {
  f <- tempfile("org_words_", fileext = ".Rmd")
  on.exit(unlink(f))
  writeBin(c(charToRaw("text\n"), as.raw(0xf8), charToRaw("l\n")), f)
  expect_error(
    org::words_per_file(f),
    paste0(f, ":2: this line is not UTF-8. Save the file as UTF-8."),
    fixed = TRUE
  )
})

test_that("a file that pandoc cannot read is an error with its message", {
  f <- write_words(c("---", "title: [no", "---", "text"))
  on.exit(unlink(f))
  expect_error(
    org::words_per_file(f),
    paste("pandoc cannot read", f),
    fixed = TRUE
  )
  expect_error(org::words_per_file(f), "YAML")
})

test_that("a wrong argument is an error", {
  expect_error(org::words_per_file(1), "paths must be a character vector")
  expect_error(
    org::words_per_file(character(), max_cell_words = NA),
    "max_cell_words must be one whole number"
  )
})

test_that("pandoc comes from the search path, then RStudio, then Quarto", {
  skip_on_os("windows")
  folder <- tempfile("org_words_bin_")
  tools <- file.path(folder, c("path", "rstudio", "quarto"))
  for (x in tools) {
    dir.create(x, recursive = TRUE)
  }
  commands <- file.path(tools, c("pandoc", "pandoc", "quarto"))
  file.create(commands)
  Sys.chmod(commands, "755")
  before <- Sys.getenv(c("PATH", "RSTUDIO_PANDOC"), names = TRUE)
  on.exit({
    do.call(Sys.setenv, as.list(before))
    unlink(folder, recursive = TRUE)
  })
  find <- function(path, rstudio) {
    Sys.setenv(
      PATH = paste(path, collapse = .Platform$path.sep),
      RSTUDIO_PANDOC = rstudio
    )
    return(org:::words_pandoc())
  }
  expect_identical(find(tools[c(1, 3)], tools[2]), commands[1])
  expect_identical(find(tools[3], tools[2]), commands[2])
  expect_identical(find(tools[3], ""), c(commands[3], "pandoc"))
  expect_error(find(folder, ""), "https://pandoc.org/installing.html")
})
