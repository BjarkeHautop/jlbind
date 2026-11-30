# Build a pre-built library for a package

Source: [`R/binaries.R`](https://github.com/BjarkeHautop/jlbind/blob/HEAD/R/binaries.R)

## Description

Builds a private library ([`build_library()`](build_library.llms.md) with `private = TRUE`) from the package at `path`, prunes it with `prune`, runs the package’s tests against it without Julia, and archives it as `<out>/<package>_<version>_<OS>-<arch>.tar.gz`, for `install_library(method = "download")`. On Windows, `JLBIND_JULIAC` must name a JuliaC that can give a library a private runtime there, such as that of [JuliaC.jl#151](https://github.com/JuliaLang/JuliaC.jl/pull/151).

## Usage

``` r
build_binary(
  path = ".",
  out = "binary",
  prune = NULL,
  check = TRUE,
  cpu_target = "sysimage",
  julia = NULL
)
```

## Arguments

|  |  |
|----|----|
| `path` | Path to the package sources. |
| `out` | Directory to write the archive to. |
| `prune` | `NULL`, a function `function(dir)` that deletes files from the library’s directory `dir`, or the path to an R script that ends in one. |
| `check` | If `TRUE`, run the package’s tests against the library first. |
| `cpu_target` | The CPUs to compile for, as Julia’s `--cpu-target`. `"sysimage"`, JuliaC’s default, compiles for the same CPUs as Julia’s own system image: it runs on any CPU and keeps numeric code fast on newer ones. `"generic"` gives a smaller library, but slower numeric code. See `vignette("build-options", "jlbind")`. |
| `julia` | Path to the `julia` executable. By default, the `JULIA` environment variable, or `julia` on the `PATH`. |

## Value

The path to the archive, invisibly.

## Examples

``` r
# In the sources of a package that uses jlbind
build_binary(prune = "tools/prune-binary.R")
```
