## R CMD check results

0 errors \| 0 warnings \| 1 note

* This is a new release.

## Resubmission

This is a resubmission. In this version I have:

* Written 'Julia' in single quotes in the title.

I have kept `path = "."` as the default of `use_jlbind()`, `use_jlbind_ci()`,
`update_entrypoints()` and `build_library()`. They are development tools that
set up or build the package the user is working on. Rcpp and rextendr, which do
the same for 'C++' and 'Rust' code, use the same default in
`Rcpp::compileAttributes(pkgdir = ".")` and `rextendr::use_extendr(path = ".")`.
The examples, vignettes and tests write only to `tempdir()`.

I have kept `installed.packages()` in `jlbind_clients()`. An R process can load
only one compiled 'Julia' library, so jlbind compiles the 'Julia' code of every
installed package that uses it into one shared library. It finds those packages
by the `Config/jlbind` field in their `DESCRIPTION`, which requires reading the
`DESCRIPTION` of every installed package. If there is a preferred way to find
all installed packages with a given `DESCRIPTION` field, I am happy to use it
instead.
