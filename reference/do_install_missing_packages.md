# Install missing packages referenced in R files

Install missing packages referenced in R files

## Usage

``` r
do_install_missing_packages(paths, packages_missing_ok = character())
```

## Arguments

- paths:

  Character vector of file or directory paths to scan.

- packages_missing_ok:

  Character vector of package names that may be missing.
  `do_install_missing_packages()` does not install them.

## Value

Invisible character vector of packages that were installed.
