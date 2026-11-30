# Build options

Source: [`vignettes/build-options.qmd`](https://github.com/BjarkeHautop/jlbind/blob/HEAD/vignettes/build-options.qmd)

This vignette covers the options for building a jlbind library, mostly for other computers: cluster nodes with different CPUs, or computers without Julia. [Using packages built on jlbind](using-clients.llms.md) covers the everyday use of `install_library()`.

## Default options

jlbind compiles the library with these options, which keep it small and fast. Most users don’t need to change them.

| Option | What it does | How to change it |
|----|----|----|
| `--output-lib` | Builds a shared library | Fixed |
| `--compile-ccallable` | Exports the clients’ functions | Fixed |
| `--trim=safe` | Removes code that can’t be reached | One client setting [`Config/jlbind/trim: false`](technical-details.llms.md#compilation-constraints-trimming) turns it off for the whole library, which makes it much larger |
| `--cpu-target=native` | Compiles for this computer’s CPU | `cpu_target` or `JULIA_CPU_TARGET` |
| `-g0` | Leaves out debug info | `julia_args` or `JLBIND_JULIA_ARGS` |

When trimming, JuliaC also passes `--experimental`, `--strip-ir` and `--strip-metadata`.

## CPU target

Use `cpu_target` if one R library is used from computers with different CPUs, such as cluster nodes sharing a home directory:

``` r
jlbind::install_library(cpu_target = "generic")
```

This table compares the options on an x86-64 Linux computer (AMD Zen 4) with Julia 1.14. Library size is the compiled library file for [CausalStructures.jl](https://github.com/BjarkeHautop/CausalStructures.jl), a package of graph algorithms; the Julia runtime it loads adds about 6 MB. Run times are relative to `"native"`, so 2× takes twice as long. Graph code is CausalStructures.jl, and the other columns are small numeric kernels. Results will differ for other packages and computers. The [benchmark code](https://github.com/BjarkeHautop/jlbind/tree/main/experiments/library-size) is in the jlbind repository.

| `cpu_target` | Runs on | Library size | Graph code | SIMD loops | `exp`/`sin` |
|----|----|---:|---:|---:|---:|
| `"native"` (default) | This CPU model | 8.9 MB | 1× | 1× | 1× |
| `"generic"` | Any CPU | 8.8 MB | 1× | 1.7–2.8× | 1.1× |
| `"sysimage"` | Any CPU | 21 MB | 1.0–1.1× | 1.0–1.1× | 0.9× |
| `"generic;native,clone_all"` | Any CPU | 13.7 MB | 1× | 1× | 2.1× |

Sorting and a scalar ODE solver took about the same time with all of them.

`"sysimage"` (JuliaC’s shorthand) compiles for the same CPUs as Julia’s own system image, a generic fallback plus copies for newer CPUs, which keeps numeric code fast across CPUs. On x86-64 that is `generic;sandybridge,-xsaveopt,clone_all;haswell,-rdrnd,base(1);x86-64-v4,-rdrnd,base(1)`; you can also list CPUs yourself.

Build options count towards whether the library is up to date, so calling `install_library()` without them rebuilds the library with the defaults. To keep a target for every build, set `JULIA_CPU_TARGET`, for example in your `.Renviron` file:

``` sh
JULIA_CPU_TARGET=generic
```

## Julia arguments

For advanced use, `julia_args` passes extra options to Julia when it compiles the library, such as `"-O3"`, or `"-g1"` to keep the debug info that jlbind removes with `-g0`. You can also set them in `JLBIND_JULIA_ARGS`, separated by spaces. They can’t change the options jlbind relies on: `--trim`, `--output-*` and `--compile-ccallable`.

## Bundled runtimes

A library loads the runtime of the Julia that built it, so that Julia stays installed. With `bundle = TRUE`, jlbind copies Julia’s runtime next to the library, into `jlbind-bundle/`, using JuliaC’s `--bundle`, so that it runs on a computer without Julia:

``` r
jlbind::build_library(
  c("pkgA", "pkgB"),
  "~/jlbind/bundle",
  cpu_target = "generic",
  bundle = TRUE
)
```

Give the users the whole directory, built on the same operating system and CPU architecture as theirs. Then they set `JLBIND_LIBRARY` to the library in it before loading the clients.

A [private library](libraries.llms.md#private-libraries) is a bundle too: it has its own copy of the runtime, whose symbols JuliaC renames (`--privatize`) so that it loads alongside other Julia runtimes. So it also runs without Julia, and takes the same disk space as a bundle.

### Bundle sizes

A bundle holds the runtime libraries Julia declares it needs, and those of the standard libraries in the packages’ Julia environment. With Julia 1.14 or later, jlbind leaves out the libraries JuliaC copies for standard libraries that nothing in the image depends on, such as OpenBLAS (36–39 MB) when no package depends on `LinearAlgebra` or `OpenBLAS_jll`. Any dependency that declares `LinearAlgebra` keeps OpenBLAS in the bundle, whether or not the compiled code calls BLAS; when it is unused, [remove it by hand](#removing-more-by-hand). These sizes are for the whole directory, with `cpu_target = "generic"`, for CausalStructures.jl (whose dependencies declare `LinearAlgebra`, though it never calls BLAS) and for a tiny package:

| Library | CausalStructures.jl, Linux | Windows | Tiny package, Linux | Windows |
|----|---:|---:|---:|---:|
| Not bundled (needs Julia) | 9.8 MB | 9.3 MB | 1.9 MB | 1.9 MB |
| Bundled, or a private library | 88 MB | 116 MB | 29 MB | 62 MB |
| Bundled and removed by hand | 20 MB | 18 MB | 11 MB | 11 MB |
| The same, archived (`.tar.gz`) | 8.2 MB | 6.5 MB | 5.7 MB | 4.1 MB |

### Removing more by hand

To get the last rows, delete `jlbind-bundle/share`, and everything in `jlbind-bundle/lib` and `jlbind-bundle/lib/julia` except `libjulia`, `libjulia-internal`, `libunwind`, `libz`, `libzstd`, `libatomic`, `libgcc_s`, `libopenlibm`, `libpcre2-8`, `libgmp` and `libmpfr`. In a private library, under `tools::R_user_dir("jlbind", "cache")`, the names of `libjulia` and `libjulia-internal` start with the library’s salt, such as `jl0f5ce2_`.

Then run `strip` on the library itself (`jlbind.so` or `jlbind.dylib`) on Linux and macOS, and on the DLLs in `jlbind-bundle` on Windows, most of whose size is debug info. Strip only those: a stripped Linux runtime crashes R, and a stripped `jlbind.dll` no longer loads. For a pre-built library, `build_binary()` does this stripping for you.

A call that needs a removed library gives an error that names it. Test every package after removing anything: code that calls BLAS, even through another package, also needs `libblastrampoline`, `libopenblas64_`, `libgfortran` and `libquadmath`.

## Offering pre-built libraries

A client can offer pre-built libraries that users install with `install_library(method = "download")`. For a package on GitHub:

``` r
jlbind::use_jlbind_binaries()
```

This writes `.github/workflows/binaries.yaml`, which you can edit. To make a release:

1.  Set `Version` in `DESCRIPTION` to the version to release, commit and push.

2.  Run `gh workflow run binaries.yaml`. On Linux, macOS and Windows, it builds and tests the library with `build_binary()`, and attaches them to a draft release `v<version>`.

3.  Run `jlbind::record_binaries()`, which writes the libraries’ URLs and SHA-256 hashes to `inst/jlbind/binaries`. Commit and push it.

4.  Publish the release on that commit:

    ``` sh
    gh release edit v<version> --draft=false --target main
    ```

5.  Bump to a development version.

Users’ downloads are checked against the hashes, so they come from the package rather than the download site. A development version lists only the last release’s libraries, so tell users to install a release (`pak::pak("owner/mypkg@*release")`) before downloading.

The workflow also gives each library a [build provenance attestation](https://docs.github.com/en/actions/how-tos/secure-your-work/use-artifact-attestations/use-artifact-attestations), so anyone can check that a library was built by the workflow, and from which commit, rather than uploaded by hand:

``` sh
gh attestation verify mypkg_0.1.0_Linux-x86_64.tar.gz --repo owner/mypkg
```

`install_library()` doesn’t check attestations; the hashes already decide which library it accepts. A private repository needs GitHub Enterprise Cloud for attestations; otherwise remove the `actions/attest` step.

`build_binary()` builds a [private library](libraries.llms.md#private-libraries) for any CPU, runs the package’s tests against it without Julia, and archives it. Its default `cpu_target = "sysimage"` compiles for the same CPUs as Julia’s own system image, so it runs on any CPU and keeps the vector instructions of newer ones. If your package’s code isn’t numeric, such as graph algorithms, `cpu_target = "generic"` gives a smaller library at about the same speed (see the [CPU target](#cpu-target) table); add it to the workflow’s `build_binary()` call.

To [remove what it doesn’t use](#removing-more-by-hand), add `tools/prune-binary.R`, a script that ends in a function `function(dir)`, which deletes files from the library’s directory `dir`. On Windows, the workflow builds with the unreleased JuliaC of [JuliaC.jl#151](https://github.com/JuliaLang/JuliaC.jl/pull/151) (`JLBIND_JULIAC`), which can give a library a private runtime there.
