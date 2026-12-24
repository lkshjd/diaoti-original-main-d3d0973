cmake_minimum_required(VERSION 3.22.1)

project(diaoti_swisseph LANGUAGES C)

add_library(
    diaoti_swisseph
    SHARED
    src/swedate.c
    src/swehouse.c
    src/swejpl.c
    src/swemmoon.c
    src/swemplan.c
    src/sweph.c
    src/swephlib.c
    src/swecl.c
    src/swehel.c
    wrapper/diaoti_swisseph.c
)

target_include_directories(
    diaoti_swisseph
    PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/src
    ${CMAKE_CURRENT_SOURCE_DIR}/wrapper
)

if(NOT WIN32)
    target_link_libraries(
        diaoti_swisseph
        PRIVATE
        m
    )
endif()

target_compile_definitions(
    diaoti_swisseph
    PRIVATE
    DIAOTI_SWISSEPH_VERSION="0.1.0-m1"
)

if(MSVC)
    target_compile_options(diaoti_swisseph PRIVATE /utf-8)
    target_compile_definitions(diaoti_swisseph PRIVATE _CRT_SECURE_NO_WARNINGS)
endif()
