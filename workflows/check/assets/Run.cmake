cmake_minimum_required(VERSION 3.21)

set(pipelang_revision "12c54d3360f3ecd0c78348e452c62ede55facd5a")
if("$ENV{PIPELANG_SOURCE}" STREQUAL "" OR "$ENV{PNP_BUILD_ROOT}" STREQUAL "")
    message(FATAL_ERROR "Set PIPELANG_SOURCE to the pinned checkout and PNP_BUILD_ROOT to an absolute build path")
endif()
get_filename_component(source "$ENV{PIPELANG_SOURCE}" ABSOLUTE)
get_filename_component(build_root "$ENV{PNP_BUILD_ROOT}" ABSOLUTE)

execute_process(
    COMMAND git -C "${source}" rev-parse HEAD
    OUTPUT_VARIABLE revision
    OUTPUT_STRIP_TRAILING_WHITESPACE
    TIMEOUT 5
    COMMAND_ERROR_IS_FATAL ANY)
if(NOT revision STREQUAL pipelang_revision)
    message(FATAL_ERROR "PNP checks require PipeLang ${pipelang_revision}. Found ${revision}")
endif()
execute_process(
    COMMAND git -C "${source}" status --porcelain --untracked-files=no
    OUTPUT_VARIABLE tracked_changes
    OUTPUT_STRIP_TRAILING_WHITESPACE
    TIMEOUT 5
    COMMAND_ERROR_IS_FATAL ANY)
if(NOT tracked_changes STREQUAL "")
    message(FATAL_ERROR "PipeLang checkout has changes to tracked files")
endif()

set(sdk_build "${build_root}/pipelang-${pipelang_revision}")
execute_process(
    COMMAND "${CMAKE_COMMAND}" -S "${source}/sdk/pipeview/model" -B "${sdk_build}"
        -DCMAKE_BUILD_TYPE=Release -DPIPELANG_BUILD_NATIVE_OBJECT_PROOF=ON
    TIMEOUT 30
    COMMAND_ERROR_IS_FATAL ANY)
execute_process(
    COMMAND "${CMAKE_COMMAND}" --build "${sdk_build}" --parallel 3
        --target pipelang-objectc pipelang_native_app_runtime pipelang-sdk-tool pipelang_json_reader
    TIMEOUT 600
    COMMAND_ERROR_IS_FATAL ANY)

set(check_build "${build_root}/checks-${pipelang_revision}")
execute_process(
    COMMAND "${CMAKE_COMMAND}" -S "${CMAKE_CURRENT_LIST_DIR}" -B "${check_build}"
        "-DPIPELANG_SOURCE=${source}" "-DPIPELANG_BUILD=${sdk_build}"
    TIMEOUT 30
    COMMAND_ERROR_IS_FATAL ANY)
execute_process(
    COMMAND "${CMAKE_COMMAND}" --build "${check_build}"
    TIMEOUT 60
    COMMAND_ERROR_IS_FATAL ANY)
execute_process(
    COMMAND "${CMAKE_CTEST_COMMAND}" --test-dir "${check_build}" --output-on-failure --no-tests=error
    TIMEOUT 20
    COMMAND_ERROR_IS_FATAL ANY)
