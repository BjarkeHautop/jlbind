# Build a Julia library from specific packages

Source: [`R/library.R`](https://github.com/BjarkeHautop/jlbind/blob/HEAD/R/library.R)

## Description

Like [`install_library()`](install_library.llms.md), but compiles only `packages` and writes the library to `out`, for package development. By default, it builds the package in the working directory into its `.jlbind/` directory, which `devtools::load_all()` then uses instead of the library from [`install_library()`](install_library.llms.md). To use a library written elsewhere, set `JLBIND_LIBRARY` to its path before loading the package.

## Usage

``` r
build_library(
  packages = ".",
  out = NULL,
  julia = NULL,
  versions = c("manifest", "compat"),
  develop = NULL,
  cpu_target = NULL,
  julia_args = NULL,
  bundle = FALSE,
  private = FALSE
)
```

## Arguments

|  |  |
|----|----|
| `packages` | Paths to package sources or installed packages, or names of installed packages. An entry containing a `/` (or `\` on Windows), or that is `"."` or `".."`, is a path; any other is a package name, so write `"./mypkg"` for the sources in the `mypkg` directory. |
| `out` | Directory to write the library to. Defaults to `.jlbind/` in the sources of `packages`, which must then be a single path. |
| `julia` | Path to the `julia` executable. By default, the `JULIA` environment variable, or `julia` on the `PATH`. |
| `versions` | Where the Julia dependency versions come from. `"manifest"` keeps the versions in the first package’s `Manifest.toml` where the other packages’ `[compat]` bounds allow. `"compat"` ignores the manifests and lets Julia’s resolver choose versions from the `[compat]` bounds alone. |
| `develop` | Paths to local Julia packages to use instead of their released versions. |
| `cpu_target` | The CPUs to compile for, as Julia’s `--cpu-target`. By default, `JULIA_CPU_TARGET`, or `"native"`. `"generic"` runs on any CPU, but numeric code can be slower. |
| `julia_args` | For advanced use: extra Julia command-line options for compiling the library, such as `"-O3"`. jlbind passes `-g0` (no debug info), which these can override (e.g. `"-g1"`), but not the options it relies on: `--trim`, `--output-*` and `--compile-ccallable`. By default, `JLBIND_JULIA_ARGS` split at spaces. |
| `bundle` | If `TRUE`, copy the Julia runtime next to the shared library, so that it runs without Julia installed. This makes the library much larger, and is only useful for giving a library to people without Julia, who set `JLBIND_LIBRARY` to it. They also need a `cpu_target` other than `"native"`. See `vignette("build-options", "jlbind")`. |
| `private` | If `TRUE`, give the library a private Julia runtime, as `private` does in [`install_library()`](install_library.llms.md). The library then loads alongside the shared one, and the packages built into it bind to it. |

## Value

The path to the library, invisibly.

## Examples

``` r
# In the sources of a package that uses jlbind
build_library()
devtools::load_all()

# Several packages, used through JLBIND_LIBRARY
lib <- build_library(c("pkg1", "pkg2"), "jlbind-lib")
Sys.setenv(JLBIND_LIBRARY = lib)
```
