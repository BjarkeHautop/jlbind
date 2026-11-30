# Report on the jlbind setup

Source: [`R/sitrep.R`](https://github.com/BjarkeHautop/jlbind/blob/HEAD/R/sitrep.R)

## Description

Prints a report to run when a package that uses jlbind doesn’t work. It shows the Julia that builds the libraries, the shared library that is loaded (or would be) and what it was built from, any private libraries (see `private` in [`install_library()`](install_library.llms.md)), the installed packages that use jlbind and whether their library is current for each, and the Julia thread count. It also works before a library has loaded.

## Usage

``` r
jlbind_sitrep(julia = NULL)
```

## Arguments

|  |  |
|----|----|
| `julia` | Path to the `julia` executable. By default, the `JULIA` environment variable, or `julia` on the `PATH`. |

## Value

Invisibly, a list with:

- `julia`: a list with `path` (`NA` if Julia was not found), `source` (`"argument"`, `"JULIA"` or `"PATH"`), `version` (`NA` if it could not be run) and `ok` (whether it is Julia 1.13 or later).

- `library`: the shared library, a list with `path`, `how` (`"loaded"`, `"failed to load"`, `"JLBIND_LIBRARY"` or `"default"`), `exists`, `build` (how it was built: the jlbind and Julia versions, when, whether it is trimmed, the CPU target and the CPU it was built on, any extra Julia arguments, whether it is a bundle and the salt of a private runtime, or `NULL`), `problems` (why it should be rebuilt or cannot load; empty if none, as when it has not been built but no installed package uses it) and `objects` (how many Julia objects R holds references to, or `NULL` if it isn’t loaded).

- `private`: the private libraries packages use, each a list like `library`, with `how` `"loaded"`, `"failed to load"` or `"private"`.

- `clients`: a data frame with one row per package that uses jlbind or that a library was built for, with the columns `package`, `version` (installed), `built` (the version in its library), `status` (`"ok"`, `"left out"`, `"not in the library"`, `"built for version <v>"`, `"Julia code changed"` or `"not installed"`), `bound` and `library` (the path of its library).

- `threads`: a list with `count` (from `JULIA_NUM_THREADS`, in each library; `NA` for `"auto"`, the CPU threads available) and `fixed` (`TRUE` once a library is loaded, after which the count cannot change).

## Examples

``` r
jlbind_sitrep()
#> ── Julia (for building the library)
#> ✖ not found: install Julia >= 1.13, or set the JULIA environment variable to its path
#> ── Library
#>   /home/runner/.cache/R/jlbind/library/jlbind.so: not built, and not needed, as no installed package uses jlbind
#> ── Packages that use jlbind
#>   none installed
#> ── Threads
#>   1 Julia thread (JULIA_NUM_THREADS unset)
```
