# List the pre-built libraries of a release in a package

Source: [`R/binaries.R`](https://github.com/BjarkeHautop/jlbind/blob/HEAD/R/binaries.R)

## Description

Downloads the pre-built libraries of a GitHub release with the [GitHub CLI](https://cli.github.com/), checks them, and writes their version, platform, URL and SHA-256 hash to `inst/jlbind/binaries`, which `install_library(method = "download")` reads. Commit the file and release that commit.

## Usage

``` r
record_binaries(path = ".", repo = NULL, tag = NULL)
```

## Arguments

|  |  |
|----|----|
| `path` | Path to the package sources. |
| `repo` | The GitHub repository, as `"owner/name"`. By default, the first GitHub URL in the package’s `URL` field. |
| `tag` | The release’s tag. By default, `v` and the package’s version. |

## Value

The path to `inst/jlbind/binaries`, invisibly.

## Examples

``` r
# In the sources of a package that uses jlbind, once its release has its
# pre-built libraries
record_binaries()
```
