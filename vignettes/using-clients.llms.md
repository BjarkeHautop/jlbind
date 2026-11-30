# Using packages built on jlbind

Source: [`vignettes/using-clients.qmd`](https://github.com/BjarkeHautop/jlbind/blob/HEAD/vignettes/using-clients.qmd)

jlbind lets R packages call Julia code compiled ahead of time into a shared library, without a Julia session. This vignette explains how that library works and how to use an R package built with jlbind. To add Julia functions to your own R package, see [Get started with jlbind](jlbind.llms.md) and [Writing bindings](technical-details.llms.md). For how jlbind compares with other ways of calling Julia from R, see [Performance](https://bjarkehautop.github.io/jlbind/vignettes/articles/performance.html).

## How it works

Julia runs one runtime per process, with one compiled image, so the clients loaded in an R session (the R packages that use jlbind) share one compiled library. jlbind builds that library for each user, combining the Julia code of all installed clients. When you run `install_library()`, jlbind finds the installed clients, compiles their binding packages into one library, and saves it under `tools::R_user_dir("jlbind", "cache")`. Loading a client loads that library and connects the client to it.

A client is bound to a library built from the version of that client currently installed. If you update a package without rebuilding the library, its functions report that the library needs to be rebuilt.

## Using a package built on jlbind

You need [Julia](https://julialang.org/install/) 1.13 or later to build the shared library, unless the package offers a [pre-built library](#pre-built-libraries).

After installing or updating an R package that uses jlbind, run:

``` r
jlbind::install_library()
```

The first build downloads and compiles the required Julia dependencies, so it may take a few minutes.

> **NOTE:**
>
> Julia cannot be restarted within an R session. If the old library has already been loaded, rebuilding it on disk does not replace the copy in memory. Restart R to use the new library.

### Pre-built libraries

Some packages offer pre-built libraries, so you don’t need Julia:

``` r
jlbind::install_library(method = "download")
```

This downloads the library of each package that offers one for your system, checked against a SHA-256 hash that comes with the installed package. Run it again after updating the package. A pre-built library is a [private library](libraries.llms.md#private-libraries) compiled for any CPU, so it is larger (20–60 MB) and numeric code can be slower than in one you build. Later builds leave it alone, unless you name its package in `packages`.

### If something doesn’t work correctly

If a package that uses jlbind doesn’t work, first check its status:

``` r
jlbind::check_bound("somepkg")
```

The most common causes are that the shared library hasn’t been built yet, or that the package was updated after the last build. For a full report, run:

``` r
jlbind::jlbind_sitrep()
```

It shows the Julia that `install_library()` would use (with its version, and whether it came from `JULIA` or the `PATH`), the library and what it was built from, each installed package that uses jlbind and whether the library is current for it, and the thread count. It works whether or not a library has loaded, and returns the same information invisibly as a list.

If the Julia installation used for the build has been removed or replaced, for example by a `juliaup` update, rebuild the library. `install_library()` rebuilds it when the Julia version differs from the one it was built with. If the version is the same, use `force = TRUE`:

``` r
jlbind::install_library(force = TRUE)
```

You can select the Julia installation to use by setting the `JULIA` environment variable or by passing `julia =` to `install_library()`.

The library is compiled for the building machine’s CPU, and may crash R on another; jlbind warns before loading it on another CPU model. If one R library is used from computers with different CPUs, see [CPU target](build-options.llms.md#cpu-target).

### Threads

Julia runs with one thread by default. To use multiple threads, set `JULIA_NUM_THREADS` before loading the first package that uses jlbind, for example in your `.Renviron` file:

``` sh
JULIA_NUM_THREADS=auto # or a number, such as 4
```

The thread count is fixed when the library is loaded, so restart R after changing it. Each [private library](libraries.llms.md#private-libraries) starts its own threads, as many as `JULIA_NUM_THREADS` says.

## When clients conflict

All clients in the shared library use one set of Julia dependencies. By default, the build starts from the versions in the `Manifest.toml` of the first client that has one, and keeps them for the other clients where their `[compat]` bounds allow. Pass `versions = "compat"` to ignore the manifests and let Julia’s resolver choose versions from the clients’ `[compat]` bounds alone.

If a client’s `[compat]` bounds conflict with those of the clients listed before it by `jlbind_clients()`, the build leaves it out; `check_bound()` says which clients it conflicts with. You can then choose which clients to build the shared library from, give the conflicting client a [private library](libraries.llms.md#private-libraries), or build [separate libraries](libraries.llms.md#separate-libraries) for separate R sessions. [Shared, private and separate libraries](libraries.llms.md) compares these and explains when to use each.

## Build options

[Build options](build-options.llms.md) covers which CPUs to compile for, extra Julia arguments, and bundling the Julia runtime so that a library runs on a computer without Julia.
