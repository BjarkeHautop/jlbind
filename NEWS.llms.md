# Changelog

Source: [`NEWS.md`](https://github.com/BjarkeHautop/jlbind/blob/HEAD/NEWS.md)

## jlbind (development version)

### New features

- Packages can offer pre-built libraries, which `install_library(method = "download")` installs without Julia. The download is checked against the SHA-256 hash the package lists, and the library is installed as the package’s private library. For package authors, `build_binary()` builds a pre-built library, `use_jlbind_binaries()` writes a GitHub Actions workflow that builds them on Linux, macOS and Windows for a release, and `record_binaries()` records them in `inst/jlbind/binaries`.

- Private libraries (`install_library(private = )`, `build_library(private = TRUE)`) now work on Windows with a JuliaC that supports it, such as that of [JuliaC.jl#151](https://github.com/JuliaLang/JuliaC.jl/pull/151).

- New environment variable `JLBIND_JULIAC` names a JuliaC (a directory, or a git URL with an optional `#<rev>`) to build with instead of release 0.3.

### Minor improvements and bug fixes

- A library is rebuilt when it was built for another version of jlbind’s interface to libraries, rather than by any other version of jlbind, so updating jlbind keeps compatible libraries. Libraries built by jlbind 0.1.0 are rebuilt once.

- jlbind loads only libraries built by jlbind, which record the packages they were built from (also for `JLBIND_LIBRARY`).

- A library compiled for another CPU model is loaded with a warning that it may crash R, instead of being refused.

- On Windows, the Julia runtime’s directory stays on the `PATH` for the session, so the runtime libraries Julia opens later (PCRE2 for any `Regex`, GMP, MPFR) are found, ahead of other programs’ copies such as those of Git or Rtools.

- On Windows, building a bundle (`bundle = TRUE`) works when R starts Julia through its 8.3 short path.

## jlbind 0.1.0

- Initial CRAN submission.
