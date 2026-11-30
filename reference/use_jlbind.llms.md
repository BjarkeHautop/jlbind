# Set up a package to use jlbind

Source: [`R/scaffold.R`](https://github.com/BjarkeHautop/jlbind/blob/HEAD/R/scaffold.R)

## Description

Adds what a package needs to call Julia code through jlbind.

## Usage

``` r
use_jlbind(path = ".", module = NULL, dir = "julia")
```

## Arguments

|  |  |
|----|----|
| `path` | Path to the package sources. |
| `module` | Name of the Julia binding package. Defaults to the package name with each `.` replaced by `_`, followed by `Bindings`. It must be unique across all packages that use jlbind, since they’re all compiled into one library. |
| `dir` | Directory under `inst/` for the binding package. |

## Details

- A Julia binding package in `inst/<dir>`, with one example function, `hello()`. An existing binding package is left alone.

- `R/jlbind-wrappers.R` (written by [`update_entrypoints()`](update_entrypoints.llms.md)), with an R function for each Julia function declared with `@rcall`.

- An `.onLoad()` that calls [`bind_client()`](bind_client.llms.md), in `R/zzz.R` (appended to it if it exists). If the package already has an `.onLoad()`, add `jlbind::bind_client(pkgname)` to it yourself.

- The `Config/jlbind`, `Imports: jlbind` and `SystemRequirements: Julia (>= 1.13)` fields in `DESCRIPTION`.

- `.jlbind/`, where [`build_library()`](build_library.llms.md) writes a library for development, in `.Rbuildignore` and `.gitignore`.

## Value

`path`, invisibly.

## Examples

``` r
# A new package in a temporary directory
pkg <- file.path(tempdir(), "mypkg")
dir.create(pkg)
writeLines(
  c(
    "Package: mypkg",
    "Title: Demo",
    "Version: 0.1.0",
    "Description: Demo.",
    "License: MIT"
  ),
  file.path(pkg, "DESCRIPTION")
)

use_jlbind(pkg)
#> Created the binding package mypkgBindings in /tmp/RtmpAosgcN/mypkg/inst/julia.
#> Wrote /tmp/RtmpAosgcN/mypkg/R/jlbind-wrappers.R (1 entrypoints).
list.files(pkg, recursive = TRUE)
#> [1] "DESCRIPTION"                     "inst/julia/Project.toml"        
#> [3] "inst/julia/src/mypkgBindings.jl" "R/jlbind-wrappers.R"            
#> [5] "R/zzz.R"

# The Julia binding package, with its example entrypoint
writeLines(readLines(file.path(pkg, "inst/julia/src/mypkgBindings.jl")))
#> """
#>     mypkgBindings
#> 
#> The R entrypoints of the R package mypkg. Each `@rcall` declaration
#> exports a Julia function to R; after changing them, run
#> `jlbind::update_entrypoints()` to regenerate the R functions that call them, in
#> `R/jlbind-wrappers.R`.
#> """
#> module mypkgBindings
#> 
#> using JLBind
#> 
#> hello(name) = "Hello, " * name * ", from Julia!"
#> 
#> @rcall hello(name::String)::String
#> 
#> end # module mypkgBindings

unlink(pkg, recursive = TRUE)
```
