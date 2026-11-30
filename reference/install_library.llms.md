# Build the Julia library

Source: [`R/library.R`](https://github.com/BjarkeHautop/jlbind/blob/HEAD/R/library.R)

## Description

Compiles the Julia code of every installed package that uses jlbind into one shared library, stored in `tools::R_user_dir("jlbind", "cache")`. Run this after you install or update one of those packages. You need Julia 1.13 or later. The first build downloads and compiles the Julia dependencies, which can take a few minutes.

## Usage

``` r
install_library(
  packages = NULL,
  julia = NULL,
  ask = interactive(),
  force = FALSE,
  versions = c("manifest", "compat"),
  develop = NULL,
  cpu_target = NULL,
  julia_args = NULL,
  bundle = FALSE,
  private = NULL,
  method = c("build", "download")
)
```

## Arguments

|  |  |
|----|----|
| `packages` | Names of the installed packages to build. By default, every package listed by [`jlbind_clients()`](jlbind_clients.llms.md). The others aren’t bound. |
| `julia` | Path to the `julia` executable. By default, the `JULIA` environment variable, or `julia` on the `PATH`. |
| `ask` | If `TRUE`, ask before building. Defaults to `interactive()`. |
| `force` | If `TRUE`, rebuild even if the library is up to date. Always on with `versions = "compat"` or `develop`. |
| `versions` | Where the Julia dependency versions come from. `"manifest"` keeps the versions in the first package’s `Manifest.toml` where the other packages’ `[compat]` bounds allow. `"compat"` ignores the manifests and lets Julia’s resolver choose versions from the `[compat]` bounds alone. |
| `develop` | Paths to local Julia packages to use instead of their released versions. |
| `cpu_target` | The CPUs to compile for, as Julia’s `--cpu-target`. By default, `JULIA_CPU_TARGET`, or `"native"`. `"generic"` runs on any CPU, but numeric code can be slower. |
| `julia_args` | For advanced use: extra Julia command-line options for compiling the library, such as `"-O3"`. jlbind passes `-g0` (no debug info), which these can override (e.g. `"-g1"`), but not the options it relies on: `--trim`, `--output-*` and `--compile-ccallable`. By default, `JLBIND_JULIA_ARGS` split at spaces. |
| `bundle` | If `TRUE`, copy the Julia runtime next to the shared library, so that it runs without Julia installed. This makes the library much larger, and is only useful for giving a library to people without Julia, who set `JLBIND_LIBRARY` to it. They also need a `cpu_target` other than `"native"`. See `vignette("build-options", "jlbind")`. |
| `private` | Names of packages among `packages` to give a library of their own, with a private Julia runtime. On Windows, that needs a JuliaC not yet released, named by `JLBIND_JULIAC`; see `vignette("libraries", "jlbind")`. By default, the packages given one by an earlier build. `character()` puts every package in the shared library. |
| `method` | `"build"` compiles the libraries with Julia. `"download"` downloads the pre-built libraries that packages offer, checked against the SHA-256 hashes the packages list, and takes no build options. |

## Details

All packages in the shared library share one Julia environment. By default, the dependencies get the versions in the first package’s `Manifest.toml`. If two packages conflict, the one listed later by [`jlbind_clients()`](jlbind_clients.llms.md) is left out, and [`check_bound()`](is_bound.llms.md) says why. To use it anyway, give it a library of its own with `private`, which has its own copy of the Julia runtime and takes more disk space and memory, or build it into a separate library with [`build_library()`](build_library.llms.md) for separate R sessions. See `vignette("libraries", "jlbind")` for how these compare.

A library is rebuilt only if it is out of date: built from other versions of the packages or their Julia code, with another version of Julia, by an incompatible version of jlbind, or with other options. If a library is already loaded, restart R to use the new one.

With `method = "download"`, packages that offer a pre-built library get it downloaded instead, so you don’t need Julia; see `vignette("using-clients", "jlbind")`.

The library is compiled for this computer’s CPU, and may crash R on another; jlbind warns before loading it on another CPU model. If one R library is used from computers with different CPUs, as on a cluster, use `cpu_target = "generic"`, or name CPUs they all support, such as `"x86-64-v3"`. See `vignette("build-options", "jlbind")` for how these compare.

## Value

The path to the shared library (invisibly), or `NULL` if there was nothing to build. With every package private, the path to the first private library.

## Examples

``` r
install_library()

# With a local checkout of a Julia dependency
install_library(develop = "~/dev/SomePackage.jl")

# Only two of the installed packages
install_library(packages = c("pkgA", "pkgB"))

# For an R library shared by computers with different CPUs
install_library(cpu_target = "generic")

# pkgB in a library of its own, as its Julia dependencies conflict with
# those of pkgA
install_library(private = "pkgB")

# The pre-built library of pkgA, without Julia
install_library("pkgA", method = "download")
```
