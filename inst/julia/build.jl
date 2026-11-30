# Compile the binding packages of jlbind's clients into one shared library.
#
#     julia --startup-file=no build.jl <output dir> [options] <binding package>...
#
# Run by build_library(). Dependencies start from the first client's
# Manifest.toml (the versions its release was tested with); a client whose
# [compat] conflicts with earlier ones is left out and listed in
# <output dir>/conflicts.
#
#   --update            resolve from [compat] alone, ignoring manifests
#   --develop=<dir>     use the package in <dir> (repeatable)
#   --no-trim           compile without --trim
#   --cpu-target=<t>    Julia's --cpu-target (default: the system image's)
#   --julia-arg=<opt>   pass <opt> to the compiling Julia (repeatable)
#   --bundle            copy the Julia runtime into <output dir>/jlbind-bundle
#   --privatize=<salt>  also rename the runtime's symbols; implies --bundle
#                       (salt: [A-Za-z_][A-Za-z0-9_]*, at most 8 characters)
#   --juliac=<spec>     JuliaC directory or git URL[#rev] instead of 0.3

import Libdl
import Pkg
import TOML

# R on Windows starts Julia through its 8.3 short path (`JULIA~1`), which makes
# JuliaC put bundled libraries in the wrong directory. Rerun via the long path.
if Sys.iswindows() &&
   !haskey(ENV, "JLBIND_LONG_PATH") &&
   dirname(Libdl.dlpath("libjulia")) != Sys.BINDIR
    cmd = `$(Base.julia_cmd()) $(PROGRAM_FILE) $ARGS`
    exit(something(run(ignorestatus(addenv(cmd, "JLBIND_LONG_PATH" => "1"))).exitcode, 1))
end

# Show Pkg's output only on failure; choose_clients() reports [compat]
# conflicts itself. Precompile once, after resolving.
ENV["JULIA_PKG_PRECOMPILE_AUTO"] = "0"
function quietly(f)
    io = IOBuffer()
    try
        f(io)
    catch e
        e isa Pkg.Resolve.ResolverError || write(stderr, take!(io))
        rethrow()
    end
end

const HERE = @__DIR__
const OUT = abspath(ARGS[1])
const UPDATE = "--update" in ARGS
const TRIM = !("--no-trim" in ARGS)
const PRIVATIZE = let a = findlast(startswith("--privatize="), ARGS)
    a === nothing ? nothing : String(chopprefix(ARGS[a], "--privatize="))
end
const BUNDLE = "--bundle" in ARGS || PRIVATIZE !== nothing
const CPU_TARGET = let a = findlast(startswith("--cpu-target="), ARGS)
    a === nothing ? nothing : String(chopprefix(ARGS[a], "--cpu-target="))
end
const SOURCES = [abspath(a) for a in ARGS[2:end] if !startswith(a, "--")]
const DEVELOP =
    [abspath(chopprefix(a, "--develop=")) for a in ARGS if startswith(a, "--develop=")]
const JULIA_ARGS =
    [String(chopprefix(a, "--julia-arg=")) for a in ARGS if startswith(a, "--julia-arg=")]
const JULIAC = let a = findlast(startswith("--juliac="), ARGS)
    a === nothing ? nothing : String(chopprefix(ARGS[a], "--juliac="))
end
isempty(SOURCES) && error("No binding packages to build.")
mkpath(OUT)

# Build from writable scratch copies, never in installed packages.
function copy_writable(src, dst)
    cp(src, dst)
    for (root, dirs, files) in walkdir(dst), f in [dirs; files]
        p = joinpath(root, f)
        islink(p) || chmod(p, filemode(p) | 0o200)
    end
    chmod(dst, filemode(dst) | 0o200)
end

const WORK = mktempdir()
const JLBIND = joinpath(WORK, "JLBind")
copy_writable(joinpath(HERE, "JLBind"), JLBIND)
const JLBIND_UUID = TOML.parsefile(joinpath(JLBIND, "Project.toml"))["uuid"]

struct Client
    name::String
    uuid::String
    path::String              # the scratch copy
    project::Dict{String,Any}
    manifest::Union{Nothing,Dict{String,Any}}
end

clients = Client[]
for src in SOURCES
    isfile(joinpath(src, "Project.toml")) || error("No Project.toml in $src.")
    project = TOML.parsefile(joinpath(src, "Project.toml"))
    name = project["name"]
    haskey(get(project, "deps", Dict()), "JLBind") ||
        error("The binding package $name (in $src) does not depend on JLBind.")
    manifest_file = joinpath(src, "Manifest.toml")
    manifest = isfile(manifest_file) ? TOML.parsefile(manifest_file) : nothing
    dst = joinpath(WORK, "clients", name)
    mkpath(dirname(dst))
    copy_writable(src, dst)
    # Use the JLBind copy here, not the one a manifest or [sources] points to.
    rm(joinpath(dst, "Manifest.toml"); force = true)
    sources = get(project, "sources", Dict())
    if haskey(sources, "JLBind")
        delete!(sources, "JLBind")
        isempty(sources) && delete!(project, "sources")
        open(io -> TOML.print(io, project), joinpath(dst, "Project.toml"), "w")
    end
    push!(clients, Client(name, project["uuid"], dst, project, manifest))
end

const IMAGE = joinpath(WORK, "JLBindImage")
const SKIPPED = Set([JLBIND_UUID; [c.uuid for c in clients]])

# The image package imports every binding package in `cs` (juliac exports the
# `@ccallable`s of all of them), seeded from `base`'s manifest.
function write_image(cs, base)
    rm(IMAGE; recursive = true, force = true)
    mkpath(joinpath(IMAGE, "src"))
    write(
        joinpath(IMAGE, "src", "JLBindImage.jl"),
        """
module JLBindImage
import JLBind
$(join(("import " * c.name for c in cs), "\n"))
end
""",
    )
    deps = Dict{String,Any}()
    if base !== nothing
        for (name, uuid) in get(base.project, "deps", Dict())
            uuid in SKIPPED || (deps[name] = uuid)
        end
        manifest = copy(base.manifest)
        entries = Dict{String,Any}()
        for (name, es) in get(manifest, "deps", Dict())
            kept = [e for e in es if !(get(e, "uuid", "") in SKIPPED)]
            isempty(kept) || (entries[name] = kept)
        end
        manifest["deps"] = entries
        open(io -> TOML.print(io, manifest), joinpath(IMAGE, "Manifest.toml"), "w")
    end
    open(joinpath(IMAGE, "Project.toml"), "w") do io
        TOML.print(
            io,
            Dict(
                "name" => "JLBindImage",
                "uuid" => "8dd3c9ef-211f-46b0-9785-0c10c04cf634",
                "version" => "0.1.0",
                "deps" => deps,
            ),
        )
    end
end

# Resolve `cs` from the first manifest among them and return its client (or
# `nothing`). Throws a `Pkg.Resolve.ResolverError` on conflicting [compat].
function resolve(cs)
    base = UPDATE ? nothing : findfirst(c -> c.manifest !== nothing, cs)
    base = base === nothing ? nothing : cs[base]
    write_image(cs, base)
    quietly(io -> Pkg.activate(IMAGE; io))
    specs = [
        Pkg.PackageSpec(path = JLBIND);
        [Pkg.PackageSpec(path = c.path) for c in cs];
        [Pkg.PackageSpec(path = d) for d in DEVELOP]
    ]
    try
        quietly() do io
            Pkg.develop(specs; io)
            Pkg.instantiate(; io)
        end
    catch e
        # E.g. a manifest from another Julia version; fall back to [compat].
        base === nothing && rethrow()
        @warn "Could not use the Manifest.toml of $(base.name); resolving " *
              "from the binding packages' [compat] bounds instead." exception = e
        rm(joinpath(IMAGE, "Manifest.toml"))
        quietly() do io
            Pkg.develop(specs; io)
            Pkg.instantiate(; io)
        end
    end
    return base
end

resolves(cs) =
    try
        resolve(cs)
        true
    catch e
        e isa Pkg.Resolve.ResolverError || rethrow()
        false
    end

# One environment means one version of each dependency, so add clients in
# order and leave out any that conflicts with those before it. `excluded` maps
# each to the clients it conflicts with (none if it can't resolve alone).
function choose_clients(clients)
    resolves(clients) && return clients, Dict{String,Vector{String}}()
    kept = Client[]
    excluded = Dict{String,Vector{String}}()
    for c in clients
        if resolves([kept; c])
            push!(kept, c)
        else
            excluded[c.name] =
                resolves([c]) ? [k.name for k in kept if !resolves([k, c])] : String[]
            @warn "Leaving $(c.name) out of the library: its dependencies " * (
                isempty(excluded[c.name]) ? "cannot be resolved." :
                "conflict with those of $(join(excluded[c.name], ", "))."
            )
        end
    end
    isempty(kept) && error("The dependencies of no binding package can be resolved.")
    resolve(kept)
    return kept, excluded
end

println("Resolving Julia dependencies...")
clients, excluded = choose_clients(clients)
Pkg.precompile()
open(joinpath(OUT, "conflicts"), "w") do io
    for (name, with) in excluded
        println(io, name, "\t", join(with, ","))
    end
end

# Report the dependency versions that differ from a client's manifest.
resolved = Dict{String,String}()
for (uuid, entry) in Pkg.dependencies()
    entry.version === nothing || (resolved[string(uuid)] = string(entry.version))
end
for c in clients
    c.manifest === nothing && continue
    differ = String[]
    for (name, es) in get(c.manifest, "deps", Dict()), e in es
        v = get(e, "version", nothing)
        r = get(resolved, get(e, "uuid", ""), nothing)
        v === nothing || r === nothing || v == r || push!(differ, "$name $r (manifest: $v)")
    end
    isempty(differ) ||
        @info "Dependencies of $(c.name) built with other versions than its " *
              "Manifest.toml has:\n  " *
              join(sort!(differ), "\n  ")
end
cp(joinpath(IMAGE, "Manifest.toml"), joinpath(OUT, "Manifest.toml"); force = true)

# JuliaC gets its own environment, so it is never compiled into the library.
quietly() do io
    Pkg.activate(; temp = true, io)
    if JULIAC === nothing
        Pkg.add(Pkg.PackageSpec(name = "JuliaC", version = "0.3"); io)
    elseif isdir(JULIAC)
        Pkg.develop(Pkg.PackageSpec(path = abspath(JULIAC)); io)
    else
        url, rev = occursin('#', JULIAC) ? split(JULIAC, '#'; limit = 2) : (JULIAC, nothing)
        Pkg.add(
            Pkg.PackageSpec(;
                url = String(url),
                rev = rev === nothing ? nothing : String(rev),
            );
            io,
        )
    end
end

using JuliaC

# A recipe rather than the CLI, to add `set_threads.c`. `-g0` drops debug info
# (most of the library's size), which nothing uses; `--julia-arg`s come later,
# so they override it.
image = JuliaC.ImageRecipe(;
    output_type = "--output-lib",
    file = joinpath(IMAGE, "src", "JLBindImage.jl"),
    project = IMAGE,
    trim_mode = TRIM ? "safe" : nothing,
    add_ccallables = true,
    c_sources = [joinpath(JLBIND, "src", "set_threads.c")],
    julia_args = ["-g0"; JULIA_ARGS],
    cpu_target = CPU_TARGET,
)
JuliaC.compile_products(image)

# The library stays at the top and finds the bundled runtime through a relative
# RUNPATH (on Windows, R puts the bundle's `bin` on the DLL search path).
const BUNDLE_DIR = joinpath(OUT, "jlbind-bundle")

# JuliaC bundles the libraries of every stdlib in the system image (e.g.
# OpenBLAS, 36 MB); remove those of stdlibs the image doesn't use, keeping what
# the runtime needs. Needs Julia >= 1.14.
function prune_bundle(dir, image)
    JuliaC._JULIA_DECLARES_RUNTIME_LIBRARIES || return
    PC = JuliaC.PackageCompiler
    used = PC.gather_stdlibs_project(PC.create_pkg_context(image.instantiated_project))
    sysimage = [m.name for m in Base._sysimage_modules]
    bundled = unique([used; intersect(PC._STDLIBS, sysimage)])
    names(libs) = Set{String}(basename.(libs))
    keep = names(
        [
            JuliaC.runtime_libraries(; codegen = !TRIM);
            [l for s in used for l in JuliaC.stdlib_libraries(s)]
        ],
    )
    unused = [l for s in setdiff(bundled, used) for l in JuliaC.stdlib_libraries(s)]
    drop = setdiff(names(unused), keep)
    removed = 0
    for (root, _, files) in walkdir(dir), f in files
        f in drop || continue
        p = joinpath(root, f)
        removed += islink(p) ? 0 : filesize(p)
        rm(p)
    end
    removed > 0 && println(
        "Removed $(round(removed / 2^20; digits = 1)) MiB of unused libraries from the bundle.",
    )
end
rm(BUNDLE_DIR; force = true, recursive = true)
link = JuliaC.LinkRecipe(;
    image_recipe = image,
    outname = joinpath(OUT, "jlbind"),
    rpath = !BUNDLE ? "@julia" : Sys.iswindows() ? "@bundle" : "jlbind-bundle/lib",
)
JuliaC.link_products(link)
if BUNDLE
    JuliaC.bundle_products(
        JuliaC.BundleRecipe(;
            link_recipe = link,
            output_dir = BUNDLE_DIR,
            privatize = something(PRIVATIZE, false),
        ),
    )
    prune_bundle(BUNDLE_DIR, image)
    if Sys.iswindows() && PRIVATIZE !== nothing
        # A private runtime on Windows is found next to the library.
        bin = joinpath(BUNDLE_DIR, "bin")
        for f in readdir(bin)
            p = joinpath(bin, f)
            isfile(p) &&
                endswith(lowercase(f), ".dll") &&
                mv(p, joinpath(OUT, f); force = true)
        end
    end
    ispath(link.outname) &&
        mv(link.outname, joinpath(OUT, basename(link.outname)); force = true)
    rm(joinpath(OUT, "julia_bindir"); force = true)
else
    # For R to find the runtime on Windows, and for jlbind_sitrep().
    write(joinpath(OUT, "julia_bindir"), Sys.BINDIR)
end
