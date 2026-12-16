cmake_minimum_required(VERSION 3.20)

# Версия хранится в config: пустой/отсутствующий компонент означает 0.
foreach(component MAJOR MINOR PATCH RC)
    set(value "0")
    if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/config/${component}.txt")
        file(READ "${CMAKE_CURRENT_SOURCE_DIR}/config/${component}.txt" value)
        string(STRIP "${value}" value)
        if(value STREQUAL "")
            set(value "0")
        endif()
    endif()
    if(NOT value MATCHES "^[0-9]+$")
        message(FATAL_ERROR "Invalid version component: ${component}")
    endif()
    string(REGEX REPLACE "^0+" "" value "${value}")
    if(value STREQUAL "")
        set(value "0")
    endif()
    string(LENGTH "${value}" version_length)
    if(version_length GREATER 9)
        message(FATAL_ERROR "Version component too large: ${component}")
    endif()
    set(VERSION_${component} "${value}")
endforeach()
project(PaperGoose_Code
    VERSION ${VERSION_MAJOR}.${VERSION_MINOR}.${VERSION_PATCH}
    DESCRIPTION "PaperGoose Code Project"
    LANGUAGES C CXX
)

message(STATUS "Версия до завершения проверок: ${PROJECT_VERSION}-RC${VERSION_RC}")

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

set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS Debug Release RelWithDebInfo MinSizeRel)
if(NOT CMAKE_BUILD_TYPE MATCHES "^(Debug|Release|RelWithDebInfo|MinSizeRel)$")
    message(FATAL_ERROR "Unsupported CMAKE_BUILD_TYPE: ${CMAKE_BUILD_TYPE}")
endif()

separate_arguments(C_FLAGS_LIST   UNIX_COMMAND "${CONFIG_C_FLAGS}")
separate_arguments(CXX_FLAGS_LIST UNIX_COMMAND "${CONFIG_CXX_FLAGS}")
separate_arguments(LINK_FLAGS_LIST UNIX_COMMAND "${CONFIG_LINK_FLAGS}")

# ============================================================
# Сбор исходников
# ============================================================

file(GLOB_RECURSE PROJECT_SOURCES CONFIGURE_DEPENDS
    ${CMAKE_SOURCE_DIR}/src/*.c
    ${CMAKE_SOURCE_DIR}/src/*.cpp
    ${CMAKE_SOURCE_DIR}/src/*.cc
    ${CMAKE_SOURCE_DIR}/src/*.cxx
    ${CMAKE_SOURCE_DIR}/inc/*.c
    ${CMAKE_SOURCE_DIR}/inc/*.cpp
    ${CMAKE_SOURCE_DIR}/inc/*.cc
    ${CMAKE_SOURCE_DIR}/inc/*.cxx
)

file(GLOB_RECURSE PROJECT_HEADERS CONFIGURE_DEPENDS
    ${CMAKE_SOURCE_DIR}/inc/*.h
    ${CMAKE_SOURCE_DIR}/inc/*.hpp
    ${CMAKE_SOURCE_DIR}/inc/*.hh
    ${CMAKE_SOURCE_DIR}/inc/*.hxx
    ${CMAKE_SOURCE_DIR}/src/*.h
    ${CMAKE_SOURCE_DIR}/src/*.hpp
    ${CMAKE_SOURCE_DIR}/src/*.hh
    ${CMAKE_SOURCE_DIR}/src/*.hxx
)

# Если main.cpp лежит в корне — добавляем его к исходникам
if(EXISTS "${CMAKE_SOURCE_DIR}/main.cpp" AND EXISTS "${CMAKE_SOURCE_DIR}/main.c")
    message(FATAL_ERROR "Both main.cpp and main.c are present; choose one entry point")
elseif(EXISTS "${CMAKE_SOURCE_DIR}/main.c")
    list(APPEND PROJECT_SOURCES "${CMAKE_SOURCE_DIR}/main.c")
elseif(EXISTS "${CMAKE_SOURCE_DIR}/main.cpp")
    list(APPEND PROJECT_SOURCES "${CMAKE_SOURCE_DIR}/main.cpp")
    message(STATUS "Добавлен корневой main.cpp")
endif()

list(REMOVE_DUPLICATES PROJECT_SOURCES)
list(SORT PROJECT_SOURCES)
string(REPLACE ";" "\n" SOURCE_LIST_TEXT "${PROJECT_SOURCES}")
file(WRITE "${CMAKE_BINARY_DIR}/papergoose-sources.txt" "${SOURCE_LIST_TEXT}\n")
message(STATUS "Список единиц трансляции: ${PROJECT_SOURCES}")

if(NOT PROJECT_SOURCES)
    message(FATAL_ERROR "Не найдено ни одного исходного файла C/C++")
endif()

# ============================================================
# GTK4 через pkg-config
# ============================================================

find_package(PkgConfig REQUIRED)
pkg_check_modules(GTK4 REQUIRED IMPORTED_TARGET gtk4)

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

target_link_libraries(${PROJECT_NAME} PRIVATE
    PkgConfig::GTK4
)

# --- Флаги компилятора из config/ ---
if(C_FLAGS_LIST)
    target_compile_options(${PROJECT_NAME} PRIVATE
        "$<$<COMPILE_LANGUAGE:C>:${C_FLAGS_LIST}>"
    )
endif()

if(CXX_FLAGS_LIST)
    target_compile_options(${PROJECT_NAME} PRIVATE
        "$<$<COMPILE_LANGUAGE:CXX>:${CXX_FLAGS_LIST}>"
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

# Smoke test of the actual application target (not an arbitrary CMake helper).
# Приложение открывает GUI-окно и не завершается само; передаём --smoke-test,
# чтобы main() сразу вышел с кодом 0 и CTest не ждал закрытия окна.
include(CTest)
if(BUILD_TESTING)
    add_test(NAME application_smoke
        COMMAND $<TARGET_FILE:${PROJECT_NAME}> --smoke-test)
    set_tests_properties(application_smoke PROPERTIES TIMEOUT 15 WORKING_DIRECTORY "${CMAKE_SOURCE_DIR}")
endif()
