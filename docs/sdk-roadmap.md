# PNP SDK roadmap and maintenance assessment

**Current proposal.** Ship the [PipeLang SDK](package-distribution.md) and one [self-hosted broker](self-hosting.md). Use PipeLang for first-party implementation, tooling and conformance, with DockPipe workflows for builds and packaging. Exclude Python, CMake and foreign-language bindings from this delivery plan. Keep independent peer testing through the public wire contract.

Review the earlier C++ preview requirement in [NET-102](specs/net-102-extraction-and-rollback.md) and [PNP #19](https://github.com/Dockpipe-Industries/pnp/issues/19) before changing their acceptance criteria.

## Historical assessment

The remainder records the previous proposal for comparison. Its language priorities and release gates are inactive in this draft.

**Review draft.** The first preview ships PipeLang and C++ on one self-hosted route. Python is the first managed binding once an identified consumer has a concrete integration ready to exercise it. Go, Rust, C#/.NET, Java, Ruby, a standalone C SDK, and Node.js with JavaScript and TypeScript are the preferred candidates for later review. Keep their order and release timing open until the Python binding provides measured maintenance costs. [NET-102 extraction plan](specs/net-102-extraction-and-rollback.md) · [PNP preview #19](https://github.com/Dockpipe-Industries/pnp/issues/19) · [PNP publication #5](https://github.com/Dockpipe-Industries/pnp/issues/5)

## Shared implementation and cost

First-party bindings should use the same PipeLang SDK through the versioned C-compatible ABI. A binding owns its language API, packaging and runtime adaptation. PipeLang owns identity, grant handling, wire behavior, deadlines, cancellation and retry semantics. Independent implementations remain possible through the public wire contract and fixtures.

Compression bindings already deal with binary buffers, streaming and callbacks. PNP adds long-lived network sessions, concurrent requests, trust and credential configuration, asynchronous cancellation, backpressure, and completion that may race with disposal. Sharing the native core removes duplicate protocol maintenance. It leaves each binding responsible for safely crossing its runtime boundary, testing package installation and native loading, and preserving the SDK's outcome semantics.

The ratings below are relative estimates of ongoing effort. **Low** means a small adaptation with an existing release lane. **Medium** adds a distinct native loading, package or runtime lifecycle burden. **High** combines multiple runtime constraints, release variants or callback/thread integration. Actual costs need a measured candidate release. The evaluator should record engineering time to package and update dependencies, release CI minutes, native target count, and servicing effort during a core or runtime upgrade. A distinct native target includes OS, architecture and runtime ABI where applicable. Run full protocol and provider conformance once per qualified core build, then run installed-package and language-lifecycle checks for every supported adapter target. A native security fix requires rebuilding and retesting each affected package that embeds or distributes the library.

## Binding design and release quality

Use Python to prove this approach before expanding the matrix. Each binding should be straightforward to read, update, install and use.

- **Keep one native boundary.** Maintain one reviewed ABI contract for types, ownership, errors, versioning and lifetimes. Generate repetitive low-level declarations and compatibility checks from that contract where generation simplifies the code. Keep the small language-facing APIs readable and reviewable. Prefer additive ABI changes and version any breaking change explicitly. Keep network behavior and policy in PipeLang.
- **Make releases repeatable.** Build the pinned core once per supported native target. Reuse that exact artifact across binding packages for the target. Automate packaging, ABI compatibility checks, clean-install fixtures and the supported-version manifest from the same input set. Rehearse repackaging after a core patch without manual edits to each binding and record any manual steps.
- **Design for normal use in each language.** Provide an idiomatic client lifetime, cancellation and typed errors with safe defaults. For Node.js, keep network work off the JavaScript event loop, deliver completion through the runtime’s supported mechanism, and test `AbortSignal` and shutdown. Give every supported package an installed quickstart covering connect, discover, one read, cancellation and cleanup. Run the quickstart in CI.
- **Measure wrapper overhead.** Compare the installed binding with a direct native ABI harness using the same pinned core, broker, provider, payloads and target machine. Measure cold startup separately from warm p50 and p95 latency, throughput, allocation and peak buffered memory. Exercise standard requests, large bounded responses and slow readers. Reuse connections for repeated calls and avoid redundant copies or cross-runtime callbacks where ownership permits. Set the budget with the first consumer before qualification and retain the baseline for regression checks.
- **Test the shared rules and the language boundary.** Reuse the same behavioral fixtures across bindings. Add focused runtime tests for cancellation racing completion, concurrent disposal, shutdown and native buffer ownership. Use the independent wire suite for protocol proof and installed-package tests to verify the language API, native loading and supported runtime matrix.

## Candidate surfaces

After Python, evaluate the preferred candidates first against consumer demand and ongoing support cost. Kotlin/JVM, R and the shell CLI surface remain lower-priority options. PHP remains the lowest-priority candidate.

| Surface | Benefit | Main cost or limitation | Estimated ongoing effort and disposition |
| --- | --- | --- | --- |
| PipeLang | Direct public access to the first-party SDK and natural fit for first-party providers and consumers. | Compiler/runtime compatibility, SDK packaging and pinned compiler qualification. | **Medium.** Preview requirement and source of shared behavior. |
| C++ | Native applications such as DockPipe can integrate without adding a managed runtime. | RAII and move semantics, callback and executor lifetime, cross-compiler builds and installed CMake linkage. | **Medium.** Preview requirement. Keep it thin over the C-compatible ABI. |
| C | Broad FFI base and a portable entry point for native services and downstream binding authors. | Stable structs, allocator ownership, handle lifecycle, shared library loading and platform calling conventions. Changes affect every binding. | **Medium baseline.** Exercise the necessary ABI in the preview. A standalone C developer package is a preferred later candidate. |
| Python | Fast path to integration fixtures, automation and server-side scripts. | Wheels and shared-library loading, GIL and event-loop handoff, cancellation while the interpreter shuts down. | **Medium.** First managed binding once a real consumer is ready. Start with that consumer’s bounded API and qualify asyncio separately if needed. |
| C#/.NET | Natural integration for .NET services, with typed results and cancellation tokens. | Native runtime assets and P/Invoke marshalling, keeping delegates alive, Task completion and disposal races. | **Medium.** Strong candidate where a .NET consumer can validate adoption. |
| Go | Useful for network services and command-line tools. | A cgo binding changes static-build and cross-compilation expectations. Context cancellation, callbacks and pointer rules need a dedicated lane. | **High.** Validate packaging with a real consumer before promising portable binaries. |
| Rust | Useful for native clients that need control over ownership and concurrency. | Unsafe FFI boundary, pinned buffers, explicit Send/Sync guarantees, async executor integration and shared or static linkage. | **Medium to high.** Validate a safe ownership wrapper first, then qualify an async interface if needed. |
| Java | Broad server-side use and a common foundation for JVM integrations. | JNI loading per platform, thread attachment, native references, completion and JVM teardown. | **High initially.** Use one qualified native bridge for JVM consumers. |
| Kotlin/JVM | Idiomatic coroutine access for Kotlin consumers. | Coroutine cancellation and dispatcher behavior require their own tests even when JNI is shared with Java. | **Medium after Java.** Evaluate on the shared JVM bridge. Android and Kotlin/Native require separate platform qualification. |
| JavaScript and TypeScript on Node.js | Useful for server applications and tooling, with one package and typed declarations. | Node-API bridge, event-loop delivery, cancellation and process exit, native prebuilds and TypeScript declaration checks. | **High.** Preferred later candidate for server applications and tooling. Offer one Node.js package with TypeScript declarations and an interface that supports cancellation through `AbortSignal`. Browser delivery requires a separate transport/runtime design. |
| Ruby | Integrates with Ruby services and automation. | Native gem variants, VM locks and callback delivery, fork/shutdown behavior in service hosts. | **Medium to high.** Require a representative process-lifecycle fixture and maintenance owner. |
| PHP | Opens the SDK to PHP applications and workers. | Native loading policy differs by deployment. Request shutdown and persistent-worker lifetime need separate evidence. | **High.** Lowest priority. Revisit only when a named PHP consumer has a concrete integration and a maintainer can support native packaging and request and worker lifecycles. |
| R | Useful where native PNP access is needed from analytical workflows. | Native package builds, GC protection and safe delivery onto the R thread. The expected concurrency model needs a concrete use case. | **Medium to high.** Evaluate demand and the bounded request surface first. |
| Shell | Useful for operators, CI and scripts. | Process startup and exit semantics, machine-readable results, SIGINT and child cleanup. Credentials must stay out of arguments and output. | **Low to medium** as a packaged CLI surface. Treat it as a command-line client without promising an in-process SDK. |

## Release sequence and longer-term options

| Option | Coverage and benefit | Maintenance cost and tradeoff |
| --- | --- | --- |
| Publish the foundation | PipeLang and C++ meet the first product need. A stable C-compatible interface gives additional consumers a starting point. | Smallest official package and support matrix. Other consumers must wait for a qualified binding or build to the public wire specification. |
| Qualify Python with a real consumer | Exercise the ABI from a managed runtime and ship the operations the consumer needs. | Measure clean-install and release CI, and rehearse one native SDK patch and one supported Python runtime upgrade. Use the results to decide whether another ecosystem is worth supporting. |
| Match the entire portable matrix | Provides first-party routes across all the listed ecosystems and a CLI surface. | Requires multiple native bridges, packaging systems, runtime lifecycles and support owners. Fourteen candidate lanes across even three native target profiles would give up to 42 combinations if every surface claimed every profile. Sharing package artifacts reduces duplication but does not remove runtime qualification. |

**Decision.** Reassess the preferred candidates after measuring Python packaging effort, CI time and upgrade servicing. Keep all candidate release dates open.

## Evidence for adding a supported binding

1. Identify the consumer, supported operations and runtime/OS/architecture combinations. Establish package ownership and a maintainer for compatibility and dependency updates.
2. Build a versioned package with a pinned native library and toolchain, then install it in a clean consumer without access to the PNP source tree. Exercise loading, version negotiation, exact-grant denial, binary payloads and the documented error mapping.
3. Exercise the language-specific lifetime boundary. Include concurrent requests, deadline and cancellation, slow-reader backpressure, callback delivery, dispose during a request, and shutdown with work pending. Verify bounded buffering, exactly one terminal outcome and clean release of native resources.
4. Rehearse a native SDK patch and a supported runtime upgrade. Verify existing applications against the promised ABI and wire combinations. Capture packaging effort, CI time, failed combinations and expected servicing work before advertising the binding.
5. Publish support only for verified package combinations and feature subsets. Track preview, supported and retired status per binding and native target. A later platform claim needs its own clean-install and behavior receipt.

The preview and full publication retain their independent-peer and product qualification gates.
