# Contributing to PNP

For an independent pull request or the bottom pull request of a stack, branch from `dev` and open the pull request into `dev`. For each upper pull request in a linear stack, branch from and target the source branch of the pull request immediately below it. Link the issue, explain behavior changes, and list the verification you ran. Maintainers promote by pull request from `dev` to `staging` and from `staging` to `master`.

Use this repository for protocol specification, reference runtime and broker, SDKs, and conformance. Keep Dockpipe integration and Cloud operations in their owning repositories. Track a story once in its owning repo and link it to related work or the shared GitHub Project.

Wire changes should describe compatibility and failure handling. Review identity and grants, replay behavior, version negotiation, and resource limits where relevant. Treat sensitive bugs under the [security policy](SECURITY.md).

## Tests and CI

Run the repository checks on Linux x86-64 with DockPipe, CMake, a C++ toolchain, and LLVM `llc` on PATH. Point `PIPELANG_SOURCE` to a clean checkout of PipeLang commit `12c54d3360f3ecd0c78348e452c62ede55facd5a` and `PNP_BUILD_ROOT` to a writable build directory outside the repository. Then run `dockpipe --workflow-file workflows/check/config.yml`. CI uses the same entry point on pull requests and pushes to `dev`, `staging` and `master`.

Use a fresh `PNP_BUILD_ROOT` when switching the C++ toolchain, system linker inputs, or pinned PipeLang checkout location. The build root retains the SDK build and staged link inputs across local runs. Workflow checks resolve DockPipe, LLVM and the linker from the current PATH.

Prefer `pipelang build` for native PipeLang targets and use DockPipe to run repeatable builds and CI. The workflow schema check can build directly with the pinned PipeLang toolchain.

The fixture check uses the SDK's generated JSON codec through its hosted reader and value-output interfaces. The pinned standalone launcher accepts command-line arguments and cancellation tokens and has no registration path for those services. `FixtureHost.cpp` binds the SDK adapters, reads the fixture with a byte cap, and supplies the elapsed-time budget. PipeLang owns the fixture assertions. CMake builds the pinned SDK and links the hosted fixture executable, and CTest supplies the independent process watchdog. Replace the PNP host and CMake project when a pinned standalone PipeLang toolchain can supply the JSON services and exercise the same fixture, timing, and watchdog checks.

Add each new PipeLang suite to CI in the same pull request that introduces it.

Use a PipeLang unit test when it proves the same behavior and failure outcome as an integration test. Use deterministic inputs and a fake monotonic clock to check deadline logic, cancellation and cleanup. Exercise real sockets, processes, the installed ABI or an independent peer when the behavior depends on that boundary.

Every test needs a behavior assertion, a timed assertion with a justified budget, and an explicit outer timeout. Assert the operation's completion and outcome within the budget with a monotonic clock. Pass remaining time into waits, I/O and child operations. Bound setup and cleanup as well as the body, and keep an independent watchdog for a hung test process. Use readiness signals and controlled time to advance tests. Report elapsed time, budget and failure context so slow tests can be investigated in CI.
