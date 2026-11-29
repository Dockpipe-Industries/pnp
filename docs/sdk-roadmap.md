# PNP SDK roadmap and maintenance assessment

**Review draft.** Use the breadth of the portable SDK matrix as a reference for evaluating PNP distribution. The first preview remains PipeLang and C++ on one self-hosted route. Each additional surface requires its own adoption decision, release evidence and support owner. [NET-102 extraction plan](specs/net-102-extraction-and-rollback.md) · [PNP preview #19](https://github.com/Dockpipe-Industries/pnp/issues/19) · [PNP publication #5](https://github.com/Dockpipe-Industries/pnp/issues/5)

## Shared implementation and cost

First-party bindings should use the same PipeLang SDK through the versioned C-compatible ABI. A binding owns its language API, packaging and runtime adaptation. PipeLang owns identity, grant handling, wire behavior, deadlines, cancellation and retry semantics. Independent implementations remain possible through the public wire contract and fixtures.

Compression bindings already deal with binary buffers, streaming and callbacks. PNP adds long-lived network sessions, concurrent requests, trust and credential configuration, asynchronous cancellation, backpressure, and completion that may race with disposal. Sharing the native core removes duplicate protocol maintenance. It leaves each binding responsible for safely crossing its runtime boundary, testing package installation and native loading, and preserving the SDK's outcome semantics.

The ratings below are relative estimates of ongoing effort. **Low** means a small adaptation with an existing release lane. **Medium** adds a distinct native loading, package or runtime lifecycle burden. **High** combines multiple runtime constraints, release variants or callback/thread integration. Actual costs need a measured candidate release. The evaluator should record engineering time to package and update dependencies, release CI minutes, native target count, and servicing effort during a core or runtime upgrade. A distinct native target includes OS, architecture and runtime ABI where applicable. Run full protocol and provider conformance once per qualified core build, then run installed-package and language-lifecycle checks for every supported adapter target. A native security fix requires rebuilding and retesting each affected package that embeds or distributes the library.

## Candidate surfaces

| Surface | Benefit | Main cost or limitation | Estimated ongoing effort and disposition |
| --- | --- | --- | --- |
| PipeLang | Direct public access to the first-party SDK and natural fit for first-party providers and consumers. | Compiler/runtime compatibility, SDK packaging and pinned compiler qualification. | **Medium.** Preview requirement and source of shared behavior. |
| C++ | Native applications such as DockPipe can integrate without adding a managed runtime. | RAII and move semantics, callback and executor lifetime, cross-compiler builds and installed CMake linkage. | **Medium.** Preview requirement. Keep it thin over the C-compatible ABI. |
| C | Broad FFI base and a portable entry point for native services and downstream binding authors. | Stable structs, allocator ownership, handle lifecycle, shared library loading and platform calling conventions. Changes affect every binding. | **Medium baseline.** Exercise the necessary ABI in the preview. Qualify a standalone C developer package for general publication. |
| Python | Fast path to integration fixtures, automation and server-side scripts. | Wheels and shared-library loading, GIL and event-loop handoff, cancellation while the interpreter shuts down. | **Medium.** Good first expansion probe. Start with a clearly bounded API and qualify asyncio before promising it. |
| C#/.NET | Natural integration for .NET services, with typed results and cancellation tokens. | Native runtime assets and P/Invoke marshalling, keeping delegates alive, Task completion and disposal races. | **Medium.** Strong candidate where a .NET consumer can validate adoption. |
| Go | Useful for network services and command-line tools. | A cgo binding changes static-build and cross-compilation expectations. Context cancellation, callbacks and pointer rules need a dedicated lane. | **High.** Validate packaging with a real consumer before promising portable binaries. |
| Rust | Useful for native clients that need control over ownership and concurrency. | Unsafe FFI boundary, pinned buffers, explicit Send/Sync guarantees, async executor integration and shared or static linkage. | **Medium to high.** Validate a safe ownership wrapper first, then qualify an async interface if needed. |
| Java | Broad server-side use and a common foundation for JVM integrations. | JNI loading per platform, thread attachment, native references, completion and JVM teardown. | **High initially.** Use one qualified native bridge for JVM consumers. |
| Kotlin/JVM | Idiomatic coroutine access for Kotlin consumers. | Coroutine cancellation and dispatcher behavior require their own tests even when JNI is shared with Java. | **Medium after Java.** Evaluate on the shared JVM bridge. Android and Kotlin/Native require separate platform qualification. |
| JavaScript and TypeScript on Node.js | Useful for server applications and tooling, with one package and typed declarations. | Node-API bridge, event-loop delivery, cancellation and process exit, native prebuilds and TypeScript declaration checks. | **High.** Evaluate when a server-side consumer needs it. Browser delivery requires a separate transport/runtime design. |
| Ruby | Integrates with Ruby services and automation. | Native gem variants, VM locks and callback delivery, fork/shutdown behavior in service hosts. | **Medium to high.** Require a representative process-lifecycle fixture and maintenance owner. |
| PHP | Opens the SDK to PHP applications and workers. | Native loading policy differs by deployment. Request shutdown and persistent-worker lifetime need separate evidence. | **High.** Establish whether a bounded request API covers the intended consumer before designing persistent connection support. |
| R | Useful where native PNP access is needed from analytical workflows. | Native package builds, GC protection and safe delivery onto the R thread. The expected concurrency model needs a concrete use case. | **Medium to high.** Evaluate demand and the bounded request surface first. |
| Shell | Useful for operators, CI and scripts. | Process startup and exit semantics, machine-readable results, SIGINT and child cleanup. Credentials must stay out of arguments and output. | **Low to medium** as a packaged CLI surface. Treat it as a command-line client without promising an in-process SDK. |

## Compare release options

| Option | Coverage and benefit | Maintenance cost and tradeoff |
| --- | --- | --- |
| Publish the foundation | PipeLang and C++ meet the first product need. A stable C-compatible interface gives additional consumers a starting point. | Smallest official package and support matrix. Other consumers must wait for a qualified binding or build to the public wire specification. |
| Expand against named consumers | Qualify one managed binding first, such as Python or .NET, to prove the ABI from a runtime with garbage collection and asynchronous completion. Add a compiled or JVM binding as demand warrants. | Each wave adds package and native-runtime release work. Maintainers can measure it and revise the next wave before committing to more ecosystems. |
| Match the entire portable matrix | Provides first-party routes across all the listed ecosystems and a CLI surface. | Requires multiple native bridges, packaging systems, runtime lifecycles and support owners. Fourteen candidate lanes across even three native target profiles would give up to 42 combinations if every surface claimed every profile. Sharing package artifacts reduces duplication but does not remove runtime qualification. |

**Proposed decision.** Publish the foundation, then use one named consumer to measure the cost of a managed binding. Select further candidates on demand and measured support burden. Keep complete matrix coverage as an option for review. A wrapper passing on one native profile does not establish support on any other profile.

## Evidence for adding a supported binding

1. Identify the consumer, supported operations and runtime/OS/architecture combinations. Establish package ownership and a maintainer for compatibility and dependency updates.
2. Build a versioned package with a pinned native library and toolchain, then install it in a clean consumer without access to the PNP source tree. Exercise loading, version negotiation, exact-grant denial, binary payloads and the documented error mapping.
3. Exercise the language-specific lifetime boundary. Include concurrent requests, deadline and cancellation, slow-reader backpressure, callback delivery, dispose during a request, and shutdown with work pending. Verify bounded buffering, exactly one terminal outcome and clean release of native resources.
4. Rehearse a native SDK patch and a supported runtime upgrade. Verify existing applications against the promised ABI and wire combinations. Capture packaging effort, CI time, failed combinations and expected servicing work before advertising the binding.
5. Publish support only for verified package combinations and feature subsets. Track preview, supported and retired status per binding and native target. A later platform claim needs its own clean-install and behavior receipt.

Until these decisions are reviewed, the candidate list is planning scope. The preview and full publication keep their existing independent-peer and product qualification gates.
