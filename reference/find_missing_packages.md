# Find missing packages referenced in R files

Find missing packages referenced in R files

## Usage

``` r
find_missing_packages(paths, packages_missing_ok = character())
```

## Arguments

- paths:

  Character vector of file or directory paths to scan.

- packages_missing_ok:

  Character vector of package names that may be missing.
  `find_missing_packages()` does not return them.

## Value

Character vector of missing package names.
