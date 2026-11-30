# Performance

Source: [`vignettes/articles/performance.qmd`](https://github.com/BjarkeHautop/jlbind/blob/HEAD/vignettes/articles/performance.qmd)

jlbind calls Julia code that was compiled ahead of time, through one `.External()` per function. The alternatives, [JuliaCall](https://github.com/JuliaInterop/JuliaCall) and [JuliaConnectoR](https://github.com/stefan-m-lenz/JuliaConnectoR), run Julia itself: JuliaCall embeds a Julia session in the R process, and JuliaConnectoR starts one in a separate process and talks to it over a socket. This article compares the three on the same Julia functions.

In short, on this machine, jlbind is ready to use 105 to 137 times sooner, and a call costs 0.912 µs rather than 8.76 µs (JuliaCall) or 207 µs (JuliaConnectoR).

## The benchmarks

The functions are those of `benchjl`, a minimal jlbind client kept next to the benchmark script:

``` julia
greet(name) = "Hello, " * name * "!"
shift(x, by) = x .+ by
```

jlbind calls them through `benchjl`, compiled into a jlbind library. JuliaCall and JuliaConnectoR evaluate the same definitions and call them with `julia_call()` and `juliaFun()`. Each interface runs in fresh R processes, since jlbind and JuliaCall can’t share one.

- **Startup**: the median time from loading the package to the result of the first call, `greet("world")`, in a new R process (R’s own startup excluded), over 10 repetitions.
- **Call overhead**: the median time of `greet("world")`, a string in and a string out, after the first call.
- **Data transfer**: the median time of `shift(x, 1)` for numeric vectors `x` of length 10 to 10⁷, which copies `x` to Julia and the result back.

Each table shows the median time for each interface and, in parentheses, how many times jlbind’s median it is.

The benchmark script is [`vignettes/articles/performance/benchmark.R`](https://github.com/BjarkeHautop/jlbind/blob/main/vignettes/articles/performance/benchmark.R). The results below were run on[^1]:

|                  |                                            |
|:-----------------|:-------------------------------------------|
| R                | 4.6.2                                      |
| Julia            | 1.13.3                                     |
| CPU              | AMD Ryzen 7 8845HS w/ Radeon 780M Graphics |
| jlbind           | 0.0.0.9000                                 |
| JuliaCall        | 0.17.6                                     |
| JuliaConnectoR   | 1.1.6                                      |
| JuliaCall commit | 947d1f3                                    |

## Startup

|  jlbind |     JuliaCall | JuliaConnectoR |
|--------:|--------------:|---------------:|
| 28.8 ms | 3.94 s (137×) |  3.02 s (105×) |

For jlbind, startup is loading the compiled library and binding the package’s routines. JuliaCall and JuliaConnectoR start Julia, and compile each function the first time it is called. With a real Julia package instead of two one-line functions, the gap is usually larger: although Julia caches a package’s precompiled code across sessions, each new session still loads it and compiles whatever the cache doesn’t cover.

## Call overhead

|   jlbind |      JuliaCall | JuliaConnectoR |
|---------:|---------------:|---------------:|
| 0.912 µs | 8.76 µs (9.6×) |  207 µs (227×) |

A jlbind call is an `.External()` call into jlbind’s C code, which calls the compiled library directly, where the arguments are converted with R’s C API. JuliaCall converts arguments and looks up the function at run time in the embedded session. JuliaConnectoR serializes the call to a separate Julia process and the result back, so each call costs a round trip.

## Data transfer

|     Length |   jlbind |      JuliaCall | JuliaConnectoR |
|-----------:|---------:|---------------:|---------------:|
|         10 | 0.962 µs |  11.1 µs (12×) |  237 µs (246×) |
|        100 |  1.69 µs | 14.5 µs (8.5×) |  261 µs (154×) |
|      1,000 |  10.1 µs | 43.6 µs (4.3×) |   262 µs (26×) |
|     10,000 |  64.9 µs |  292 µs (4.5×) |  389 µs (6.0×) |
|    100,000 |   183 µs |  2.95 ms (16×) |  2.16 ms (12×) |
|  1,000,000 |  4.02 ms | 33.8 ms (8.4×) | 18.9 ms (4.7×) |
| 10,000,000 |   112 ms |  471 ms (4.2×) |  291 ms (2.6×) |

## Footnotes

[^1]: Using the development version of JuliaCall, which fixes several issues, including failing on Ubuntu 24 ([JuliaCall#265](https://github.com/JuliaInterop/JuliaCall/pull/265)).
