#=============================================================================
# Advent of Code 2026 - C++ / CUDA
#=============================================================================
cmake_minimum_required(VERSION 3.24 FATAL_ERROR)

if(NOT DEFINED CMAKE_CUDA_HOST_COMPILER)
    set(CMAKE_CUDA_HOST_COMPILER g++-14)
endif()

if(NOT DEFINED CMAKE_CUDA_ARCHITECTURES)
    set(CMAKE_CUDA_ARCHITECTURES native)
endif()

project(AOC2026 VERSION 0.1 LANGUAGES CXX CUDA)

if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release)
endif()

set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
find_package(CUDAToolkit REQUIRED)

add_library(aoc_common INTERFACE)
add_library(aoc::common ALIAS aoc_common)
target_include_directories(aoc_common INTERFACE ${CMAKE_CURRENT_SOURCE_DIR}/common)


function(aoc_set_common_compile_options target_name)
    target_compile_options(${target_name} PRIVATE
        "$<$<COMPILE_LANGUAGE:CXX>:-Wall;-Wextra>"
        "$<$<COMPILE_LANGUAGE:CUDA>:--compiler-options=-Wall;--compiler-options=-Wextra>"
        "$<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda;-Wno-deprecated-gpu-targets>"
    )
endfunction()

function(aoc_add_day DAY_NAME DAY_SRC)
    add_executable(${DAY_NAME} "${DAY_SRC}")
    set_target_properties(${DAY_NAME} PROPERTIES
                        RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")
    aoc_set_common_compile_options(${DAY_NAME})
    target_link_libraries(${DAY_NAME} PRIVATE aoc::common)    
endfunction()

file(GLOB DAY_SOURCES CONFIGURE_DEPENDS
     ${CMAKE_CURRENT_SOURCE_DIR}/day*/main.cpp
     ${CMAKE_CURRENT_SOURCE_DIR}/day*/main.cu
     ${CMAKE_CURRENT_SOURCE_DIR}/cuda_demo/main.cu)

foreach(src IN LISTS DAY_SOURCES)
    get_filename_component(dir  "${src}" DIRECTORY)
    get_filename_component(name "${dir}" NAME)
    aoc_add_day(${name} "${src}")
endforeach()

message(STATUS "found: ${DAY_SOURCES}")


