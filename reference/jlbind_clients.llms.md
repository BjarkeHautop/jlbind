# List the packages that use jlbind

Source: [`R/clients.R`](https://github.com/BjarkeHautop/jlbind/blob/HEAD/R/clients.R)

## Description

Lists the installed packages that [`install_library()`](install_library.llms.md) will compile. A package uses jlbind if its `DESCRIPTION` has a `Config/jlbind` field. If a package is installed in more than one library, the copy that `library()` would load is the one listed.

## Usage

``` r
jlbind_clients(lib.loc = NULL)
```

## Arguments

|           |                                                     |
|-----------|-----------------------------------------------------|
| `lib.loc` | Library paths to search. Defaults to `.libPaths()`. |

## Value

A data frame with one row per package and the columns `package`, `version`, `module` (the name of its Julia binding package), `path` (where the binding package is), `trim` (`FALSE` if it sets `Config/jlbind/trim: false`) and `hash` (a hash of the binding package’s files, which the library records to tell when it is out of date).

## Examples

``` r
jlbind_clients()
#> [1] package version module  path    trim    hash   
#> <0 rows> (or 0-length row.names)
```
