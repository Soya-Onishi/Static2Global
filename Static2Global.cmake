cmake_minimum_required(VERSION 4.4)

# static2global(
#   <base-library-name> <replaced-library-name>
#   FUNCTION <.c abs path> <base function name>
#   FUNCTION ...
# )
# 
# .c file path is required if multiple same name functions are in library.
function(static2global S2G_BASE_LIB_NAME S2G_REPL_LIB_NAME)
    set(_S2G_OBJCOPY_PROMOTION_PARAMS "")
    set(_S2G_FUNCTION_GROUP "")
    set(_S2G_IS_GROUP_PROCESSING FALSE)

    foreach(ARG IN LISTS ARGN) 
        if("${ARG}" STREQUAL "FUNCTION")
            if(_S2G_IS_GROUP_PROCESSING) 
                _s2g_set_parameters(_S2G_OBJCOPY_PROMOTION_PARAMS)
            endif()

            set(_S2G_IS_GROUP_PROCESSING TRUE)
            set(_S2G_FUNCTION_GROUP "")
        else()
            list(APPEND _S2G_FUNCTION_GROUP "${ARG}")
        endif()
    endforeach()

    if(_S2G_IS_GROUP_PROCESSING)
        _s2g_set_parameters(_S2G_OBJCOPY_PROMOTION_PARAMS)
    endif()

    _s2g_add_hock_of_replace_command()
endfunction()

function(_s2g_set_parameters _S2G_PROMO_PARAMS)
    list(LENGTH _S2G_FUNCTION_GROUP _n)
    if(NOT _n EQUAL 2)
        message(FATAL_ERROR "FUNCTION requires <.c abs path> <name_a>")
    endif()
    
    list(GET _S2G_FUNCTION_GROUP 0 _S2G_C_SOURCE_PATH)
    list(GET _S2G_FUNCTION_GROUP 1 _S2G_BASE_FUNC_NAME)

    set(_S2G_PARAM "${_S2G_C_SOURCE_PATH}:${_S2G_BASE_FUNC_NAME}")

    set(_S2G_APPENDED_PROMO_PARAMS ${${_S2G_PROMO_PARAMS}})
    list(APPEND _S2G_APPENDED_PROMO_PARAMS "${_S2G_PARAM}")
    set(${_S2G_PROMO_PARAMS} ${_S2G_APPENDED_PROMO_PARAMS} PARENT_SCOPE)
endfunction()

# `add_library` with name of `S2G_REPL_LIB_NAME`.
# This library has same object files of `S2G_BASE_LIB_NAME` except for 
# files specified in the static2global function parameter.
# Instead of excepted object files, object files with symbols promoted to global are used.
function(_s2g_add_hock_of_replace_command)
    if(NOT TARGET "${S2G_BASE_LIB_NAME}")
        message(FATAL_ERROR "static2global: base library '${S2G_BASE_LIB_NAME}' is not a target")
    endif()

    find_program(_S2G_OBJCOPY NAMES "${CMAKE_OBJCOPY}" objcopy REQUIRED)
    find_program(_S2G_AR NAMES "${CMAKE_AR}" ar REQUIRED)

    set(_S2G_REPL_ARCHIVE
        "${CMAKE_CURRENT_BINARY_DIR}/${CMAKE_STATIC_LIBRARY_PREFIX}${S2G_REPL_LIB_NAME}${CMAKE_STATIC_LIBRARY_SUFFIX}")
    set(_S2G_WORK_DIR "${CMAKE_CURRENT_BINARY_DIR}/${S2G_REPL_LIB_NAME}_s2g")

    add_custom_command(TARGET "${S2G_BASE_LIB_NAME}" POST_BUILD
        COMMAND "${CMAKE_COMMAND}" -E make_directory "${_S2G_WORK_DIR}"
        COMMAND "${CMAKE_COMMAND}" -E copy "$<TARGET_FILE:${S2G_BASE_LIB_NAME}>" "${_S2G_REPL_ARCHIVE}"
        VERBATIM
    )

    foreach(_S2G_PARAM IN LISTS _S2G_OBJCOPY_PROMOTION_PARAMS)
        if(NOT "${_S2G_PARAM}" MATCHES "^(.+):([^:]+)$")
            message(FATAL_ERROR "static2global: invalid promotion parameter '${_S2G_PARAM}'")
        endif()
        set(_S2G_OBJECT "$<TARGET_OBJECTS:${S2G_BASE_LIB_NAME},SOURCE_FILES:${CMAKE_MATCH_1}>")
        set(_S2G_FUNC   "${CMAKE_MATCH_2}")

        set(_S2G_OBJECT_NAME "$<PATH:GET_FILENAME,${_S2G_OBJECT}>")
        set(_S2G_WORK_OBJECT "${_S2G_WORK_DIR}/${_S2G_OBJECT_NAME}")

        string(MD5 _S2G_OBJECT_KEY "${_S2G_OBJECT}")
        if(NOT _S2G_COPIED_${_S2G_OBJECT_KEY})
            set(_S2G_COPIED_${_S2G_OBJECT_KEY} TRUE)
            add_custom_command(TARGET "${S2G_BASE_LIB_NAME}" POST_BUILD
                COMMAND "${CMAKE_COMMAND}" -E copy "${_S2G_OBJECT}" "${_S2G_WORK_OBJECT}"
                COMMAND_EXPAND_LISTS
                VERBATIM
            )
        endif()

        add_custom_command(TARGET "${S2G_BASE_LIB_NAME}" POST_BUILD
            COMMAND "${_S2G_OBJCOPY}" "--globalize-symbol=${_S2G_FUNC}" "${_S2G_WORK_OBJECT}"
            VERBATIM
        )
    endforeach()

    foreach(_S2G_PARAM IN LISTS _S2G_OBJCOPY_PROMOTION_PARAMS)
        string(REGEX REPLACE ":[^:]+$" "" _S2G_C_SOURCE_FILE "${_S2G_PARAM}")
        set(_S2G_OBJECT "$<TARGET_OBJECTS:${S2G_BASE_LIB_NAME},SOURCE_FILES:${_S2G_C_SOURCE_FILE}>")

        string(MD5 _S2G_OBJECT_KEY "${_S2G_OBJECT}")
        if(NOT _S2G_REPLACED_${_S2G_OBJECT_KEY})
            set(_S2G_REPLACED_${_S2G_OBJECT_KEY} TRUE)
            add_custom_command(TARGET "${S2G_BASE_LIB_NAME}" POST_BUILD
                COMMAND "${_S2G_AR}" r "${_S2G_REPL_ARCHIVE}"
                        "${_S2G_WORK_DIR}/$<PATH:GET_FILENAME,${_S2G_OBJECT}>"
                VERBATIM
            )
        endif()
    endforeach()

    add_library("${S2G_REPL_LIB_NAME}" STATIC IMPORTED GLOBAL)
    set_target_properties("${S2G_REPL_LIB_NAME}" PROPERTIES
        IMPORTED_LOCATION "${_S2G_REPL_ARCHIVE}"
    )
    add_dependencies("${S2G_REPL_LIB_NAME}" "${S2G_BASE_LIB_NAME}")
endfunction()
