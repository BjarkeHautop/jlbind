# Count the Julia objects R holds

Source: [`R/sitrep.R`](https://github.com/BjarkeHautop/jlbind/blob/HEAD/R/sitrep.R)

## Description

The number of Julia objects that R currently holds references to (the `RRef`s returned by the packages that use jlbind), across all of these packages. An object is released once R garbage-collects every reference to it, so this is useful for checking that a package doesn’t leak objects.

## Usage

``` r
object_count()
```

## Value

A number, or `NULL` if no Julia library is loaded.

## Examples

``` r
object_count()
#> NULL
```
