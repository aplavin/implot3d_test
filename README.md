# implot3d from Julia

Julia demo using [Dear ImGui](https://github.com/ocornut/imgui) +
[ImPlot3D](https://github.com/brenocq/implot3d) via the
[`CImGui.jl`](https://github.com/JuliaImGui/CImGui.jl) wrapper and a locally
built `libcimplot3d` that links against the same `libcimgui` that CImGui.jl
loads — so the ImGui context is shared between Julia and our 3D plot library.

## Build + run

```sh
nix-shell                              # cmake + clang; skip if you have everything installed globally
julia --project=. -e 'using Pkg; Pkg.instantiate()'
julia --project=. build.jl             # clones cimplot3d (recursive) + cmake build
julia --project=. app.jl               # opens GLFW window with the demo
```

`build.jl` clones [cimgui/cimplot3d](https://github.com/cimgui/cimplot3d)
(with `brenocq/implot3d` as a pinned submodule) into `cpp/deps/cimplot3d/`
the first time you run it, then runs `cmake` to produce
`cpp/build/libcimplot3d.dylib`. Subsequent runs skip the clone.

Currently macOS only (the dlopen path in `app.jl` ends in `.dylib`).

## Files

- [`app.jl`](app.jl) — render loop + `@ccall`s into `libcimplot3d` for the 3D plot
- [`build.jl`](build.jl) — clone + cmake driver
- [`cpp/CMakeLists.txt`](cpp/CMakeLists.txt) — compiles cimplot3d + implot3d sources, linking against the `libcimgui` shipped with CImGui.jl
- [`shell.nix`](shell.nix) — build deps
