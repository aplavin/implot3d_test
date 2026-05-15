using CImGuiPack_jll

const ROOT     = @__DIR__
const SRC_DIR  = joinpath(ROOT, "cpp")
const BUILD    = joinpath(SRC_DIR, "build")
const DEPS     = joinpath(SRC_DIR, "deps")
const CIMPLOT3D = joinpath(DEPS, "cimplot3d")
const ARTIFACT = CImGuiPack_jll.artifact_dir

# Pinned cimplot3d commit. The implot3d submodule SHA is determined by this
# commit, so a recursive clone gives matched cimplot3d <-> implot3d versions.
const CIMPLOT3D_URL = "https://github.com/cimgui/cimplot3d.git"
const CIMPLOT3D_SHA = "8c1c16e98fdddc4b3ee78bf0f89e0dd708be79e0"

if !isdir(CIMPLOT3D)
    mkpath(DEPS)
    @info "Cloning cimplot3d (with implot3d submodule)" url=CIMPLOT3D_URL sha=CIMPLOT3D_SHA
    run(`git clone --recurse-submodules $CIMPLOT3D_URL $CIMPLOT3D`)
    run(`git -C $CIMPLOT3D checkout $CIMPLOT3D_SHA`)
    run(`git -C $CIMPLOT3D submodule update --init --recursive`)
end

mkpath(BUILD)
cd(BUILD) do
    run(`cmake -DCMAKE_BUILD_TYPE=Release -DCIMGUI_ARTIFACT=$ARTIFACT $SRC_DIR`)
    run(`cmake --build . -j --config Release`)
end

@info "Built" lib=joinpath(BUILD, "libcimplot3d.dylib")
