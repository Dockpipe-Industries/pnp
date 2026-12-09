cmake_minimum_required(VERSION 3.21)
project(PnpRepositoryChecks LANGUAGES CXX)

enable_testing()
find_program(dockpipe_executable dockpipe NO_CACHE REQUIRED)
find_program(llvm_llc NAMES llc-18 llc-15 llc NO_CACHE REQUIRED)
find_program(native_linker ld NO_CACHE REQUIRED)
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
set(library_json "a54eadd868e4e4ec185b077dd4558a12c37aa596707434a523b8d19cec8d4a66")
set(library_processes "d62377923a01f1a1bfda171507adb1e442f1f7ea1e188a4a97977f96009b2680")
set(library_testing "85fb2993a172017daecfc4a3b3f1d37eb1b7a152aa9c7284718a5db54a6c15a7")
foreach(library IN ITEMS json processes testing)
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

# Reuse PipeLang's SDK staging and manifest validation for the standalone workflow check.
set(link_sdk "${CMAKE_BINARY_DIR}/link-sdk")
if(IS_SYMLINK "${link_sdk}")
    message(FATAL_ERROR "Expected a build-owned link SDK directory, not a symlink")
endif()
if(NOT EXISTS "${link_sdk}/link-sdk.json")
    # The pinned staging tool requires a fresh directory after an interrupted run.
    file(REMOVE_RECURSE "${link_sdk}")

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

set(check_sources
    src/Checks.pipe
    src/CheckAssertions.pipe
    src/CheckClock.pipe
    src/fixtures/ControlFixture.pipe
    src/fixtures/Fixture.pipe
    src/fixtures/FixtureFrame.pipe
    src/fixtures/FixtureSetup.pipe
    src/fixtures/FixtureVector.pipe)
set(checks "${CMAKE_BINARY_DIR}/pnp-repository-checks")
add_custom_command(OUTPUT "${checks}"
    COMMAND "${object_compiler}" --project-root "${CMAKE_CURRENT_SOURCE_DIR}"
        --project-entry Checks.pipe --source-libraries "${references_file}"
        --entry Pnp.RepositoryChecks.Checks.Run --target linux-x64 --profile release
        --executable --llc "${llvm_llc}" --linker "${native_linker}"
        --link-sdk "${link_sdk}" --link-sdk-sha256 "${link_sdk_sha256}" --output "${checks}"
    DEPENDS "${object_compiler}" "${link_sdk}/link-sdk.json" "${references_file}"
        "${link_tools}" "${llvm_llc}" "${native_linker}"
        ${check_sources}
    VERBATIM)
add_custom_target(repository-checks ALL DEPENDS "${checks}")

set(fixture_object "${CMAKE_BINARY_DIR}/fixture.o")
add_custom_command(OUTPUT "${fixture_object}"
    COMMAND "${object_compiler}" --project-root "${CMAKE_CURRENT_SOURCE_DIR}"
        --project-entry Checks.pipe --source-libraries "${references_file}"
        --entry Pnp.RepositoryChecks.Fixture.Verify --host-symbol pnp_fixture
        --target linux-x64 --profile release --llc "${llvm_llc}" --output "${fixture_object}"
    DEPENDS "${object_compiler}" "${references_file}" "${link_tools}" "${llvm_llc}"
        ${check_sources}
    VERBATIM)
add_executable(pnp-fixture-check FixtureHost.cpp "${fixture_object}")
target_compile_features(pnp-fixture-check PRIVATE cxx_std_20)
target_include_directories(pnp-fixture-check PRIVATE
    "${PIPELANG_SOURCE}/sdk/pipeview/model/native/include"
    "${PIPELANG_SOURCE}/modules/json/include")
find_package(Threads REQUIRED)
target_link_libraries(pnp-fixture-check PRIVATE
    "${runtime}" "${PIPELANG_BUILD}/json/libpipelang_json_reader.a" Threads::Threads)

add_test(NAME workflow-schema COMMAND "${checks}" workflow-schema "${repo_root}" "${dockpipe_executable}")
add_test(NAME net-201-fixture-integrity COMMAND pnp-fixture-check
    "${repo_root}/docs/specs/fixtures/net-201-control.json")
set_tests_properties(workflow-schema net-201-fixture-integrity PROPERTIES TIMEOUT 5)
