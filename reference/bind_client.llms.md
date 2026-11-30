# Bind a package to the Julia library

Source: [`R/runtime.R`](https://github.com/BjarkeHautop/jlbind/blob/HEAD/R/runtime.R)

## Description

Call this from the `.onLoad()` of a package that uses jlbind; [`use_jlbind()`](use_jlbind.llms.md) sets that up. The first call loads the compiled library, and each call binds one package’s routines to it. If the library is missing or was built from another version of the package, the package isn’t bound and its functions give an error; [`check_bound()`](is_bound.llms.md) says why.

## Usage

``` r
bind_client(pkg)
```

## Arguments

|       |                   |
|-------|-------------------|
| `pkg` | The package name. |

## Details

The library is the shared one from [`install_library()`](install_library.llms.md), unless `JLBIND_LIBRARY` names another, the package was loaded with `pkgload::load_all()` and has one from [`build_library()`](build_library.llms.md), or [`install_library()`](install_library.llms.md) built a private library for it. A development library is used if it is private or the package is the first one bound, and it is rebuilt as the package loads if it is out of date with the package’s sources, as when its Julia code has changed. A library that has already loaded cannot be replaced, so after a change, restart R. A private library loads alongside the shared one.

To run Julia with more threads, set `JULIA_NUM_THREADS` (a number or `"auto"`) before loading the first package that uses jlbind. Each library starts that many.

## Value

Invisibly, `TRUE` if the package is bound and `FALSE` if not.

## Examples

``` r
# In a package's R/zzz.R, as use_jlbind() writes it
.onLoad <- function(libname, pkgname) {
  jlbind::bind_client(pkgname)
}
```
