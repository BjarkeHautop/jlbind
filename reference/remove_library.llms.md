# Remove the Julia library

Source: [`R/library.R`](https://github.com/BjarkeHautop/jlbind/blob/HEAD/R/library.R)

## Description

Deletes the libraries built by [`install_library()`](install_library.llms.md), with everything else jlbind stores in `tools::R_user_dir("jlbind", "cache")`, and the record of which packages have a private library. Packages that use jlbind can’t call their Julia code until you run [`install_library()`](install_library.llms.md) again.

## Usage

``` r
remove_library(ask = interactive())
```

## Arguments

|       |                                                              |
|-------|--------------------------------------------------------------|
| `ask` | If `TRUE`, ask before removing. Defaults to `interactive()`. |

## Details

Libraries that [`build_library()`](build_library.llms.md) wrote elsewhere are left alone, as are the Julia packages that builds downloaded into Julia’s package depot; run `Pkg.gc()` in Julia to remove the ones nothing uses.

## Value

`TRUE` if there was a library to remove, otherwise `FALSE`, invisibly.

## Examples

``` r
remove_library()
```
