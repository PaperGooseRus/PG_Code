cmake_minimum_required(VERSION 3.20)

project(PaperGoose_Code
    VERSION 0.1.0
    DESCRIPTION "PaperGoose Code Project"
    LANGUAGES C CXX
)

# --- Стандарты языка ---
set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# --- Экспорт compile_commands.json для clang-tidy ---
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# --- Каталоги вывода ---
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/bin)
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/lib)
set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/lib)

# --- Включаемые каталоги ---
include_directories(${CMAKE_SOURCE_DIR}/inc)

# ============================================================
# Чтение конфигурации сборки из config/
# ============================================================

function(read_config_file NAME DEFAULT_VALUE OUT_VAR)
    set(FILE "${CMAKE_SOURCE_DIR}/config/${NAME}")
    if(EXISTS "${FILE}")
        file(READ "${FILE}" CONTENT)
        string(STRIP "${CONTENT}" CONTENT)
        string(REPLACE "\n" " " CONTENT "${CONTENT}")
        string(REPLACE "\r" " " CONTENT "${CONTENT}")
        string(STRIP "${CONTENT}" CONTENT)
        if(CONTENT STREQUAL "")
            set(${OUT_VAR} "${DEFAULT_VALUE}" PARENT_SCOPE)
            message(STATUS "config/${NAME}: пуст, используется значение по умолчанию: ${DEFAULT_VALUE}")
        else()
            set(${OUT_VAR} "${CONTENT}" PARENT_SCOPE)
            message(STATUS "config/${NAME}: ${CONTENT}")
        endif()
    else()
        set(${OUT_VAR} "${DEFAULT_VALUE}" PARENT_SCOPE)
        message(STATUS "config/${NAME}: не найден, используется значение по умолчанию: ${DEFAULT_VALUE}")
    endif()
endfunction()

set(DEFAULT_C_FLAGS   "-Wall -Wextra")
set(DEFAULT_CXX_FLAGS "-Wall -Wextra")
set(DEFAULT_LINK_FLAGS "")

read_config_file("BUILD_TYPE.txt" "Debug" CONFIG_BUILD_TYPE)
read_config_file("C_FLAGS.txt"    "${DEFAULT_C_FLAGS}"   CONFIG_C_FLAGS)
read_config_file("CXX_FLAGS.txt"  "${DEFAULT_CXX_FLAGS}" CONFIG_CXX_FLAGS)
read_config_file("LINK_FLAGS.txt" "${DEFAULT_LINK_FLAGS}" CONFIG_LINK_FLAGS)

if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE "${CONFIG_BUILD_TYPE}" CACHE STRING "Тип сборки" FORCE)
    message(STATUS "CMAKE_BUILD_TYPE установлен из config/BUILD_TYPE.txt: ${CMAKE_BUILD_TYPE}")
endif()

separate_arguments(C_FLAGS_LIST   UNIX_COMMAND "${CONFIG_C_FLAGS}")
separate_arguments(CXX_FLAGS_LIST UNIX_COMMAND "${CONFIG_CXX_FLAGS}")
separate_arguments(LINK_FLAGS_LIST UNIX_COMMAND "${CONFIG_LINK_FLAGS}")

# ============================================================
# Сбор исходников
# ============================================================

file(GLOB_RECURSE PROJECT_SOURCES
    ${CMAKE_SOURCE_DIR}/src/*.c
    ${CMAKE_SOURCE_DIR}/src/*.cpp
)

file(GLOB_RECURSE PROJECT_HEADERS
    ${CMAKE_SOURCE_DIR}/inc/*.h
    ${CMAKE_SOURCE_DIR}/inc/*.hpp
)

# Если main.cpp лежит в корне — добавляем его к исходникам
if(EXISTS ${CMAKE_SOURCE_DIR}/main.cpp)
    list(APPEND PROJECT_SOURCES ${CMAKE_SOURCE_DIR}/main.cpp)
    message(STATUS "Добавлен корневой main.cpp")
endif()

# Fallback на случай опечатки mian.cpp
if(NOT PROJECT_SOURCES)
    if(EXISTS ${CMAKE_SOURCE_DIR}/mian.cpp)
        message(STATUS "В src нет исходников, используется mian.cpp из корня")
        set(PROJECT_SOURCES ${CMAKE_SOURCE_DIR}/mian.cpp)
    else()
        message(FATAL_ERROR "Не найдено ни одного исходного файла C/C++")
    endif()
endif()

# ============================================================
# Исполняемый файл
# ============================================================

add_executable(${PROJECT_NAME}
    ${PROJECT_SOURCES}
    ${PROJECT_HEADERS}
)

target_include_directories(${PROJECT_NAME} PRIVATE
    ${CMAKE_SOURCE_DIR}/inc
)

# --- Флаги компилятора из config/ ---
if(C_FLAGS_LIST)
    target_compile_options(${PROJECT_NAME} PRIVATE
        $<$<COMPILE_LANGUAGE:C>:${C_FLAGS_LIST}>
    )
endif()

if(CXX_FLAGS_LIST)
    target_compile_options(${PROJECT_NAME} PRIVATE
        $<$<COMPILE_LANGUAGE:CXX>:${CXX_FLAGS_LIST}>
    )
endif()

# --- Определение DEBUG для Debug-сборки ---
target_compile_definitions(${PROJECT_NAME} PRIVATE
    $<$<CONFIG:Debug>:DEBUG>
)

# --- Флаги компоновщика из config/ ---
if(LINK_FLAGS_LIST)
    target_link_options(${PROJECT_NAME} PRIVATE ${LINK_FLAGS_LIST})
endif()

# ============================================================
# Документация Doxygen
# ============================================================

find_package(Doxygen QUIET)
if(DOXYGEN_FOUND)
    add_custom_target(docs
        COMMAND ${DOXYGEN_EXECUTABLE} ${CMAKE_SOURCE_DIR}/Doxyfile
        WORKING_DIRECTORY ${CMAKE_SOURCE_DIR}
        COMMENT "Генерация документации через Doxygen"
        VERBATIM
    )
else()
    message(STATUS "Doxygen не найден - цель docs недоступна")
endif()

# ============================================================
# Копирование config в каталог сборки
# ============================================================

if(EXISTS ${CMAKE_SOURCE_DIR}/config)
    add_custom_command(TARGET ${PROJECT_NAME} POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E copy_directory
            ${CMAKE_SOURCE_DIR}/config
            $<TARGET_FILE_DIR:${PROJECT_NAME}>/config
        COMMENT "Копирование config в каталог сборки"
    )
endif()
