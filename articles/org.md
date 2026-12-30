# Introduction to org

An analysis has three parts, and each part has its own needs:

- **Code** is under version control. It is often public.
- **Results** are shared with collaborators, and the older results stay
  available.
- **Data** can be sensitive. It stays apart from the code and the
  results.

`org` keeps the three parts in separate folders. One call,
[`org::initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md),
finds or creates the folders and sources your functions. The rest of the
analysis reads every path from
[`org::project`](https://www.rwhite.no/org/reference/project.md).

## A first project

This section builds a small project and runs it. All the code on this
page runs when the page is built, unless the text says otherwise.

A project has one run script, `Run.R`, and a folder `R/` that holds the
functions. This project has two functions:

``` r
dir.create("analysis/R", recursive = TRUE)
dir.create("data")

writeLines(
  "id,age
1,34
2,51
3,47",
  "data/people.csv"
)

writeLines(
  "clean_data <- function() {
  return(read.csv(org::path(org::project$data_raw, 'people.csv')))
}",
  "analysis/R/clean_data.R"
)

writeLines(
  "table_1 <- function(d) {
  tab <- data.frame(n = nrow(d), mean_age = mean(d$age))
  write.csv(
    tab,
    org::path(org::project$results_today, 'table_1.csv'),
    row.names = FALSE
  )
  return(tab)
}",
  "analysis/R/table_1.R"
)
```

`Run.R` starts with
[`org::initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md):

``` r
proj <- org::initialize_project(
  env = .GlobalEnv,
  home = "analysis",
  results = "results",
  data_raw = "data"
)
#> Sourcing all code inside analysis/R into R_GlobalEnv
```

- `home` is the folder that holds `Run.R` and `R/`.
- `results` is the folder for the output. `org` creates a folder with
  today’s date inside it.
- `data_raw` is a name that you choose. Each extra argument becomes a
  folder in
  [`org::project`](https://www.rwhite.no/org/reference/project.md).
- `env = .GlobalEnv` makes your functions available in the session. Use
  another environment only when you need to keep them apart.

The rest of `Run.R` calls the functions:

``` r
d <- clean_data()
table_1(d)
#>   n mean_age
#> 1 3       44
```

The table is in the folder of today:

``` r
list.files("results", recursive = TRUE)
#> [1] "2026-12-30/table_1.csv"
```

## Project folders

[`org::project`](https://www.rwhite.no/org/reference/project.md) holds
every folder of the project:

``` r
org::project$home
#> [1] "analysis/"
org::project$data_raw
#> [1] "data/"
org::project$results_today
#> [1] "results/2026-12-30/"
```

A run on another day writes to another folder, so the older results
stay.
[`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md)
deletes a folder with a date in its name only when it is empty. A hidden
file, for example `.DS_Store`, does not count, and is deleted with the
folder.

### Name the results folder

Give `results_subfolder` to use a name instead of the date. Use it for
the versions of an analysis:

``` r
proj <- org::initialize_project(
  env = .GlobalEnv,
  home = "analysis",
  results = "results",
  results_subfolder = "v01",
  data_raw = "data"
)
#> Sourcing all code inside analysis/R into R_GlobalEnv

org::project$results_today
#> [1] "results/v01/"
```

### Change the results folder

[`org::set_results()`](https://www.rwhite.no/org/reference/set_results.md)
changes the results folder of a project that is already initialized:

``` r
org::set_results("results_sensitivity")

org::project$results_today
#> [1] "results_sensitivity/2026-12-30/"
```

## Work on several computers

Each argument for a folder takes several paths, and `org` uses the first
path that exists. The same `Run.R` then works for every person on the
project. This code does not run here, because it needs the folders of
three computers:

``` r
org::initialize_project(
  env = .GlobalEnv,
  home = c(
    "/Users/teammate1/analysis3/",
    "/home/teammate2/analysis3/",
    "C:/Users/teammate3/analysis3/"
  ),
  results = c(
    "/Users/teammate1/Dropbox/analysis3/",
    "/home/teammate2/dropbox/analysis3/",
    "C:/Users/teammate3/Dropbox/analysis3/"
  )
)
```

## Construct paths

[`org::path()`](https://www.rwhite.no/org/reference/path.md) joins its
arguments with one `/`. It removes a repeated `/`, so it does not matter
whether a folder ends with one:

``` r
org::path(org::project$data_raw, "people.csv")
#> [1] "data/people.csv"
org::path("folder//", "//file.txt")
#> [1] "folder/file.txt"
org::path("folder", c("a.csv", "b.csv"))
#> [1] "folder/a.csv" "folder/b.csv"
```

## How the code is sourced

[`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md)
sources every `.R` file in `R/`. The order depends only on the file
names, and it is the same on every computer.
[`org::sort_for_sourcing()`](https://www.rwhite.no/org/reference/sort_for_sourcing.md)
gives that order:

``` r
org::sort_for_sourcing(c("plot.R", "01_data.R", "_cfg.R"))
#> [1] "_cfg.R"    "01_data.R" "plot.R"
```

Functions can call each other in any order, so the order matters only
for code that runs when the file is sourced.

### Limit the length of a file

`max_loc_per_file` stops the project when a file holds too many lines of
code. A blank line or a comment does not count.
[`org::loc_per_file()`](https://www.rwhite.no/org/reference/loc_per_file.md)
gives the count of each file:

``` r
org::loc_per_file(c("analysis/R/clean_data.R", "analysis/R/table_1.R"))
#> analysis/R/clean_data.R    analysis/R/table_1.R 
#>                       3                       9
```

``` r
org::initialize_project(
  env = .GlobalEnv,
  home = "analysis",
  max_loc_per_file = 5
)
#> Error:
#> ! These files hold more than 5 code lines:
#>   /tmp/RtmpxxwhZ0/org_vignette_1d3e5dddc46e/analysis/R/table_1.R (9)
#> Split them, or raise max_loc_per_file.
```

## When a function is missing

[`initialize_project()`](https://www.rwhite.no/org/reference/initialize_project.md)
sources only the files whose names end in `.R` or `.r`, and only in the
top level of `R/`. List the files that it finds:

``` r
basename(org::ls_files("analysis/R", regexp = "\\.[rR]$"))
#> [1] "clean_data.R" "table_1.R"
```

To source other folders too, name them in `folders_to_be_sourced`.
