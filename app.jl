using CImGui
import GLFW, ModernGL

const LIBCIMPLOT3D = joinpath(@__DIR__, "cpp", "build", "libcimplot3d.dylib")

CImGui.set_backend(:GlfwOpenGL3)

# Mirrors of the C structs we hand to libcimplot3d. Layouts must match
# cimplot3d.h exactly.
struct ImVec2
    x::Cfloat
    y::Cfloat
end

struct ImVec4
    x::Cfloat
    y::Cfloat
    z::Cfloat
    w::Cfloat
end

# IMPLOT3D_AUTO sentinels -> ask implot3d to choose colors / sizes / markers.
const AUTO     = Cfloat(-1)
const AUTO_COL = ImVec4(0, 0, 0, -1)

struct ImPlot3DSpec
    LineColor::ImVec4
    LineColors::Ptr{Cvoid}
    LineWeight::Cfloat
    FillColor::ImVec4
    FillColors::Ptr{Cvoid}
    FillAlpha::Cfloat
    Marker::Cint
    MarkerSize::Cfloat
    MarkerSizes::Ptr{Cfloat}
    MarkerLineColor::ImVec4
    MarkerLineColors::Ptr{Cvoid}
    MarkerFillColor::ImVec4
    MarkerFillColors::Ptr{Cvoid}
    Offset::Cint
    Stride::Cint
    Flags::Cint
end

default_spec() = ImPlot3DSpec(
    AUTO_COL, C_NULL, 1.0f0,
    AUTO_COL, C_NULL, AUTO,
    Cint(-1),                # ImPlot3DMarker_Auto
    AUTO, C_NULL,
    AUTO_COL, C_NULL,
    AUTO_COL, C_NULL,
    Cint(0), Cint(-1), Cint(0),
)

scatter_spec() = ImPlot3DSpec(
    AUTO_COL, C_NULL, 1.0f0,
    AUTO_COL, C_NULL, AUTO,
    Cint(2),                 # ImPlot3DMarker_Square (visible default)
    Cfloat(4), C_NULL,
    AUTO_COL, C_NULL,
    AUTO_COL, C_NULL,
    Cint(0), Cint(-1), Cint(0),
)

create_context()      = @ccall LIBCIMPLOT3D.ImPlot3D_CreateContext()::Ptr{Cvoid}
destroy_context(ctx)  = @ccall LIBCIMPLOT3D.ImPlot3D_DestroyContext(ctx::Ptr{Cvoid})::Cvoid

begin_plot(title, size::ImVec2, flags::Integer=0) =
    @ccall LIBCIMPLOT3D.ImPlot3D_BeginPlot(title::Cstring, size::ImVec2, flags::Cint)::Bool
end_plot()           = @ccall LIBCIMPLOT3D.ImPlot3D_EndPlot()::Cvoid

setup_axes(xl, yl, zl) = @ccall LIBCIMPLOT3D.ImPlot3D_SetupAxes(
    xl::Cstring, yl::Cstring, zl::Cstring,
    Cint(0)::Cint, Cint(0)::Cint, Cint(0)::Cint,
)::Cvoid

plot_line(label, xs::Vector{Cfloat}, ys::Vector{Cfloat}, zs::Vector{Cfloat}, spec::ImPlot3DSpec) =
    @ccall LIBCIMPLOT3D.ImPlot3D_PlotLine_FloatPtr(
        label::Cstring,
        xs::Ptr{Cfloat}, ys::Ptr{Cfloat}, zs::Ptr{Cfloat},
        length(xs)::Cint, spec::ImPlot3DSpec,
    )::Cvoid

plot_scatter(label, xs::Vector{Cfloat}, ys::Vector{Cfloat}, zs::Vector{Cfloat}, spec::ImPlot3DSpec) =
    @ccall LIBCIMPLOT3D.ImPlot3D_PlotScatter_FloatPtr(
        label::Cstring,
        xs::Ptr{Cfloat}, ys::Ptr{Cfloat}, zs::Ptr{Cfloat},
        length(xs)::Cint, spec::ImPlot3DSpec,
    )::Cvoid

plot_surface(label, xs::Vector{Cfloat}, ys::Vector{Cfloat}, zs::Vector{Cfloat},
             nx::Integer, ny::Integer, spec::ImPlot3DSpec) =
    @ccall LIBCIMPLOT3D.ImPlot3D_PlotSurface_FloatPtr(
        label::Cstring,
        xs::Ptr{Cfloat}, ys::Ptr{Cfloat}, zs::Ptr{Cfloat},
        Cint(nx)::Cint, Cint(ny)::Cint,
        Cdouble(0)::Cdouble, Cdouble(0)::Cdouble, spec::ImPlot3DSpec,
    )::Cvoid

show_demo_window(p_open::Ref{Bool}) =
    @ccall LIBCIMPLOT3D.ImPlot3D_ShowDemoWindow(p_open::Ptr{Bool})::Cvoid

function helix_data(n::Integer)
    t  = range(0, 6π; length=n)
    xs = Cfloat.(cos.(t))
    ys = Cfloat.(sin.(t))
    zs = Cfloat.(t ./ (3π) .- 1)
    xs, ys, zs
end

function surface_grid(nx::Integer, ny::Integer)
    xs = Vector{Cfloat}(undef, nx * ny)
    ys = Vector{Cfloat}(undef, nx * ny)
    zs = Vector{Cfloat}(undef, nx * ny)
    k = 1
    for i in 0:nx-1, j in 0:ny-1
        x = -2 + 4 * i / (nx - 1)
        y = -2 + 4 * j / (ny - 1)
        xs[k] = x
        ys[k] = y
        zs[k] = sin(sqrt(x^2 + y^2) * 2) * exp(-(x^2 + y^2) / 4)
        k += 1
    end
    xs, ys, zs
end

function main()
    isfile(LIBCIMPLOT3D) || error("libcimplot3d.dylib not built; run `julia --project build.jl`")

    ctx_imgui = CImGui.CreateContext()
    ctx_plot3d = create_context()
    @assert ctx_plot3d != C_NULL

    line_xs, line_ys, line_zs = helix_data(1000)
    sample_xs, sample_ys, sample_zs = helix_data(60)

    nx, ny = 50, 50
    surf_xs, surf_ys, surf_zs = surface_grid(nx, ny)

    show_demo = Ref(false)
    timeout = parse(Float64, get(ENV, "AUTO_CLOSE", "0"))
    deadline = timeout > 0 ? time() + timeout : Inf

    try
        CImGui.render(ctx_imgui; window_title="ImPlot3D in Julia",
                                 clear_color=Ref(Cfloat[0.10, 0.12, 0.16, 1.0])) do
            CImGui.SetNextWindowSize(CImGui.ImVec2(900, 720), CImGui.ImGuiCond_FirstUseEver)
            CImGui.Begin("3D plots")

            CImGui.Text("Drag in plot to rotate; scroll to zoom.")
            CImGui.Checkbox("Show ImPlot3D demo window", show_demo)

            spec = default_spec()
            sspec = scatter_spec()

            if begin_plot("Helix", ImVec2(-1, 350))
                setup_axes("x", "y", "z")
                plot_line("helix", line_xs, line_ys, line_zs, spec)
                plot_scatter("samples", sample_xs, sample_ys, sample_zs, sspec)
                end_plot()
            end

            if begin_plot("Surface", ImVec2(-1, 350))
                setup_axes("x", "y", "z")
                plot_surface("z = sin(2r) e^(-r^2/4)", surf_xs, surf_ys, surf_zs, nx, ny, spec)
                end_plot()
            end

            CImGui.End()

            show_demo[] && show_demo_window(show_demo)

            if time() > deadline
                return :imgui_exit_loop
            end
            yield()
        end
    finally
        destroy_context(ctx_plot3d)
    end
end

if !isempty(Base.PROGRAM_FILE)
    main()
end
