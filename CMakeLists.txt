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

# --- Сбор исходников ---
file(GLOB_RECURSE PROJECT_SOURCES
    ${CMAKE_SOURCE_DIR}/src/*.c
    ${CMAKE_SOURCE_DIR}/src/*.cpp
)

file(GLOB_RECURSE PROJECT_HEADERS
    ${CMAKE_SOURCE_DIR}/inc/*.h
    ${CMAKE_SOURCE_DIR}/inc/*.hpp
)

# Если в src пока нет файлов — используем корневой mian.cpp как временную точку входа
if(NOT PROJECT_SOURCES)
    message(STATUS "В src нет исходников, используется mian.cpp из корня")
    set(PROJECT_SOURCES ${CMAKE_SOURCE_DIR}/mian.cpp)
endif()

# --- Исполняемый файл ---
add_executable(${PROJECT_NAME}
    ${PROJECT_SOURCES}
    ${PROJECT_HEADERS}
)

target_include_directories(${PROJECT_NAME} PRIVATE
    ${CMAKE_SOURCE_DIR}/inc
)

# --- Предупреждения компилятора ---
if(MSVC)
    target_compile_options(${PROJECT_NAME} PRIVATE /W4)
else()
    target_compile_options(${PROJECT_NAME} PRIVATE -Wall -Wextra -Wpedantic)
endif()

# --- Опции отладки/релиза ---
if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Debug CACHE STRING "Тип сборки" FORCE)
endif()

# --- Цель для генерации документации Doxygen ---
find_package(Doxygen QUIET)
if(DOXYGEN_FOUND)
    add_custom_target(docs
        COMMAND ${DOXYGEN_EXECUTABLE} ${CMAKE_SOURCE_DIR}/Doxyfile
        WORKING_DIRECTORY ${CMAKE_SOURCE_DIR}
        COMMENT "Генерация документации через Doxygen"
        VERBATIM
    )
else()
    message(STATUS "Doxygen не найден — цель docs недоступна")
endif()

# --- Копирование config в каталог сборки (по необходимости) ---
if(EXISTS ${CMAKE_SOURCE_DIR}/config)
    add_custom_command(TARGET ${PROJECT_NAME} POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E copy_directory
            ${CMAKE_SOURCE_DIR}/config
            $<TARGET_FILE_DIR:${PROJECT_NAME}>/config
        COMMENT "Копирование config в каталог сборки"
    )
endif()