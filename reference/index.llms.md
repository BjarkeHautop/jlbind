# Function reference

## Building the library

Compile the Julia code of the installed packages that use jlbind.

[`install_library()`](install_library.qmd)  
Build the Julia library

[`build_library()`](build_library.qmd)  
Build a Julia library from specific packages

[`remove_library()`](remove_library.qmd)  
Remove the Julia library

[`jlbind_clients()`](jlbind_clients.qmd)  
List the packages that use jlbind

## At run time

Bind a package to the compiled library, and check on it.

[`bind_client()`](bind_client.qmd)  
Bind a package to the Julia library

[`is_bound()`](is_bound.qmd) [`check_bound()`](is_bound.qmd)  
Check whether a package is bound to the Julia library

[`jlbind_sitrep()`](jlbind_sitrep.qmd)  
Report on the jlbind setup

[`object_count()`](../reference/object_count.llms.md)  
Count the Julia objects R holds

## Package development

Set up a package to use jlbind.

[`use_jlbind()`](../reference/use_jlbind.llms.md)  
Set up a package to use jlbind

[`update_entrypoints()`](update_entrypoints.qmd)  
Update the list of Julia functions R can call

[`use_jlbind_ci()`](use_jlbind_ci.qmd)  
Check a package with its Julia code on GitHub Actions

## Pre-built libraries

Offer libraries that users download instead of building.

[`use_jlbind_binaries()`](use_jlbind_binaries.qmd)  
Offer pre-built libraries with GitHub Actions

[`build_binary()`](build_binary.qmd)  
Build a pre-built library for a package

[`record_binaries()`](record_binaries.qmd)  
List the pre-built libraries of a release in a package
