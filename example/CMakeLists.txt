cmake_minimum_required(VERSION 4.4)
project(static2global_example C)

include(${CMAKE_CURRENT_LIST_DIR}/../Static2Global.cmake)

add_library(base STATIC
    ${CMAKE_CURRENT_LIST_DIR}/a.c
    ${CMAKE_CURRENT_LIST_DIR}/b.c
)

# make static function `f` and `h` global function.
static2global(base repl
    FUNCTION ${CMAKE_CURRENT_LIST_DIR}/a.c f
    FUNCTION ${CMAKE_CURRENT_LIST_DIR}/b.c h
)

add_executable(app main.c)

# By using replaced library, `repl`, 
# `main.c` can call `f` and `h` functions.
target_link_libraries(app PRIVATE repl)
