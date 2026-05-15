cmake_minimum_required(VERSION 3.15)
project(cimplot3d CXX)

set(CMAKE_CXX_STANDARD 11)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

# CImGuiPack artifact directory (must contain include/ and lib/)
if(NOT DEFINED CIMGUI_ARTIFACT)
    message(FATAL_ERROR "Pass -DCIMGUI_ARTIFACT=<path to CImGuiPack_jll artifact>")
endif()

set(CIMGUI_INCLUDE_DIR "${CIMGUI_ARTIFACT}/include")
set(CIMGUI_LIB "${CIMGUI_ARTIFACT}/lib/libcimgui.dylib")

if(NOT EXISTS "${CIMGUI_INCLUDE_DIR}/imgui.h")
    message(FATAL_ERROR "imgui.h not found in ${CIMGUI_INCLUDE_DIR}")
endif()
if(NOT EXISTS "${CIMGUI_LIB}")
    message(FATAL_ERROR "libcimgui.dylib not found at ${CIMGUI_LIB}")
endif()

# cimplot3d sources are fetched by ../build.jl into deps/cimplot3d
# (cimplot3d.cpp/.h plus implot3d/ as a git submodule pinned to a matching SHA).
set(CIMPLOT3D_DIR "${CMAKE_CURRENT_SOURCE_DIR}/deps/cimplot3d")
if(NOT EXISTS "${CIMPLOT3D_DIR}/cimplot3d.cpp")
    message(FATAL_ERROR "cimplot3d sources not found at ${CIMPLOT3D_DIR}; run julia build.jl first")
endif()

add_library(cimplot3d SHARED
    ${CIMPLOT3D_DIR}/cimplot3d.cpp
    ${CIMPLOT3D_DIR}/implot3d/implot3d.cpp
    ${CIMPLOT3D_DIR}/implot3d/implot3d_items.cpp
    ${CIMPLOT3D_DIR}/implot3d/implot3d_meshes.cpp
    ${CIMPLOT3D_DIR}/implot3d/implot3d_demo.cpp
)

target_include_directories(cimplot3d PRIVATE
    ${CIMGUI_INCLUDE_DIR}
    ${CIMPLOT3D_DIR}
    ${CIMPLOT3D_DIR}/implot3d
)

# These MUST match the flags CImGuiPack was built with (see
# JuliaImGui/cimgui-pack CMakeLists), otherwise ImGuiContext / ImGuiIO
# layouts diverge and ImPlot3D::BeginPlot dereferences garbage.
target_compile_definitions(cimplot3d PRIVATE
    IMGUI_DISABLE_OBSOLETE_FUNCTIONS=1
    IMGUI_ENABLE_TEST_ENGINE
)

# Link directly to libcimgui.dylib so ImGui::*, ImPlot::*, and the
# ImGuiContext global all resolve to the library Julia already loaded.
target_link_libraries(cimplot3d PRIVATE "${CIMGUI_LIB}")

# macOS: allow runtime relocation; we'll override the absolute install_name
# with @rpath/@loader_path so the consuming program can resolve libcimgui
# via its own loaded copy.
if(APPLE)
    set_target_properties(cimplot3d PROPERTIES
        INSTALL_RPATH "@loader_path;${CIMGUI_ARTIFACT}/lib"
        BUILD_WITH_INSTALL_RPATH TRUE
    )
endif()
