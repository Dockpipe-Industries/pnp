cmake_minimum_required(VERSION 3.21)
project(PnpRepositoryChecks LANGUAGES NONE)

enable_testing()
find_program(dockpipe_executable dockpipe NO_CACHE REQUIRED)
find_program(llvm_llc NAMES llc-18 llc-15 llc NO_CACHE REQUIRED)
find_program(native_linker ld NO_CACHE REQUIRED)
find_program(jq_executable jq NO_CACHE REQUIRED)
get_filename_component(repo_root "${CMAKE_CURRENT_SOURCE_DIR}/../../.." ABSOLUTE)

set(PIPELANG_SOURCE "" CACHE PATH "Checkout of the pinned PipeLang dev commit")
set(PIPELANG_BUILD "" CACHE PATH "Native build of the pinned PipeLang SDK")
set(object_compiler "${PIPELANG_BUILD}/sdk-tools/pipelang-objectc")
set(runtime "${PIPELANG_BUILD}/libpipelang_native_app_runtime.a")
set(sdk_tool "${PIPELANG_BUILD}/sdk-tools/pipelang-sdk-tool")
set(libraries "${PIPELANG_SOURCE}/sdk/libraries")
set(stage_script "${PIPELANG_SOURCE}/workflows/native.debug/assets/scripts/stage-runtime-sdk.sh")

set(references "{}")
string(JSON references SET "${references}" protocol [["pipelang.source-library-references.v1"]])
string(JSON references SET "${references}" libraries [=[[]]=])
set(index 0)
set(library_processes "d62377923a01f1a1bfda171507adb1e442f1f7ea1e188a4a97977f96009b2680")
set(library_testing "85fb2993a172017daecfc4a3b3f1d37eb1b7a152aa9c7284718a5db54a6c15a7")
foreach(library IN ITEMS processes testing)
    set(root "${libraries}/${library}")
    string(REPLACE "\\" "\\\\" json_root "${root}")
    string(REPLACE "\"" "\\\"" json_root "${json_root}")
    set(reference "{}")
    string(JSON reference SET "${reference}" root "\"${json_root}\"")
    string(JSON reference SET "${reference}" descriptor [["library.json"]])
    string(JSON reference SET "${reference}" sha256 "\"${library_${library}}\"")
    string(JSON references SET "${references}" libraries "${index}" "${reference}")
    math(EXPR index "${index} + 1")
endforeach()
set(references_file "${CMAKE_BINARY_DIR}/source-libraries.json")
file(CONFIGURE OUTPUT "${references_file}" CONTENT "@references@\n" @ONLY)

# Reuse PipeLang's own SDK staging and manifest validation. The app uses no
# authored C or C++ host. The only application sources are the .pipe files.
set(link_sdk "${CMAKE_BINARY_DIR}/link-sdk")
if(NOT EXISTS "${link_sdk}/link-sdk.json")
    execute_process(
        COMMAND bash "${stage_script}" "${object_compiler}" "${runtime}" "${link_sdk}"
            "${PIPELANG_BUILD}/native-app-runtime-compiler" "${sdk_tool}"
        TIMEOUT 20
        COMMAND_ERROR_IS_FATAL ANY)
endif()
file(SHA256 "${link_sdk}/link-sdk.json" link_sdk_sha256)

set(link_tools "${CMAKE_BINARY_DIR}/link-tools.txt")
file(CONFIGURE OUTPUT "${link_tools}" CONTENT "@llvm_llc@
@native_linker@
" @ONLY)

set(checks "${CMAKE_BINARY_DIR}/pnp-repository-checks")
add_custom_command(OUTPUT "${checks}"
    COMMAND "${object_compiler}" --project-root "${CMAKE_CURRENT_SOURCE_DIR}"
        --project-entry Entry.pipe --source-libraries "${references_file}"
        --entry Pnp.RepositoryChecks.Checks.Run --target linux-x64 --profile release
        --executable --llc "${llvm_llc}" --linker "${native_linker}"
        --link-sdk "${link_sdk}" --link-sdk-sha256 "${link_sdk_sha256}" --output "${checks}"
    DEPENDS "${object_compiler}" "${link_sdk}/link-sdk.json" "${references_file}"
        "${link_tools}" "${llvm_llc}" "${native_linker}"
        src/Entry.pipe src/Fixture.pipe
    VERBATIM)
add_custom_target(repository-checks ALL DEPENDS "${checks}")

foreach(check IN ITEMS workflow-schema net-201-fixture-integrity)
    add_test(NAME "${check}" COMMAND "${checks}" "${check}" "${repo_root}" "${dockpipe_executable}" "${jq_executable}")
    set_tests_properties("${check}" PROPERTIES TIMEOUT 5)
endforeach()
