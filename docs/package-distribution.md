# Distributing PNP as a PipeLang SDK

**Proposal for [PNP #5](https://github.com/Dockpipe-Industries/pnp/issues/5) and [the installed preview](https://github.com/Dockpipe-Industries/pnp/issues/19).** A consumer should be able to build with the published PNP and PipeServe SDKs in a clean checkout, then repeat the locked build offline. No sibling repositories, handwritten file hashes, Python or CMake should be needed.

## What exists and what needs proving

The [PipeLang project contract](https://github.com/Dockpipe-Industries/pipelang/blob/518a1040292208a65e9f1b821b662a681978451f/docs/concepts/pipelang-projects.md#source-library-descriptor) already describes a versioned `library.json` with a complete inventory of source paths and SHA-256 digests. An external library reference pins the descriptor bytes and supplies a machine-local root. Libraries bundled with a selected SDK can instead use the SDK manifest pin. [PipeServe's client descriptor](https://github.com/Dockpipe-Industries/pipeserve/blob/6fd886484eac907aeb239d93c93e46810209b43e/native-client/src/library.json) illustrates the inventory.

These checks establish source integrity. Before adding tooling, exercise the latest published PipeLang SDK against both libraries. Record which steps below already work, including descriptor generation, transitive resolution and cache reuse. Send each missing capability to PipeLang with a minimal failing consumer. Treat the registry layout and lock fields below as proposed interfaces.

## Who ships what

| Owner | Deliverable |
| --- | --- |
| PNP | One versioned source SDK with core, client, provider, identity, broker and test modules. Ship the broker executable separately per target. A client should compile without hosting a broker. |
| PipeServe | An independently versioned SDK using the same publication contract. Exercise [the installed PNP lookup](https://github.com/Dockpipe-Industries/pipeserve/issues/14) in a consumer fixture to avoid a circular SDK dependency. |
| PipeLang | Package metadata, resolver, lock format, integrity verification, local cache and compiler integration. |
| Proposed `pipelang-packages` repository | Registry schema and fixtures, publisher authorization, catalog generation, registry Terraform, promotion and recovery procedures. |
| DockPipe workflows | Run pinned PipeLang tools for build, test and publication. Consumers can resolve packages independently of the DockPipe package store. |

Keep the registry domain, storage, credentials, catalog, approval process and release cadence independent of DockPipe packages. Publish public SDK releases only. Keep private packages on explicitly configured origins with separate trust and cache access.

## From a dependency to an installed library

1. The project declares a package name, version constraint and registry identity. Start with exact versions. Bind each namespace to an allowed registry before resolution. A missing private package fails locally without querying a public index.
2. On explicit resolution or update, verify catalog authenticity against configured trust roots. Resolve the complete dependency graph, reject conflicts and cycles, and write a portable project lock. Include registry identity, exact versions, dependency edges, artifact sizes and SHA-256 digests, descriptor pins, compatible toolchain and selected SDK digests. Exclude credentials and local paths.
3. A locked build uses those pins directly. Check the local cache first. On a miss fetch the exact archive, enforce size and extraction limits, reject unsafe paths and links, and verify the archive, descriptors and source inventory. Stage privately and publish atomically. Cancellation or failure leaves the last verified entry intact.
4. Generate local source-library references for the verified roots. Pass them to PipeLang through `--source-libraries`. A clean offline build reports the missing package and digest if any required input is absent. It never silently updates the lock.
5. A dependency update produces a reviewable lock diff. Restoring the previous lock restores the old dependency graph while the pinned artifacts remain available.

### Cache behavior to qualify

| Layer | Identity and expected behavior |
| --- | --- |
| Download | Store verified bytes by SHA-256 within a user or trust domain. Two projects sharing a pin download once. Revalidate restored cache entries. |
| Installed sources | Key by archive digest and extraction format version. Generate absolute paths locally after restore. |
| Compiled outputs | Scope by toolchain, SDK and link inputs, target OS, architecture, ABI, compiler flags and the complete selected source and dependency graph. A flag change reuses downloads and recompiles affected outputs. |
| CI | Hash the lock, build configuration and relevant source files for the workflow cache lookup. Prove any file hashing helper on the pinned runner. A cache hit still requires verification. |

Use a configurable disk budget and evict unused entries first. Protect active builds from eviction. Measure cold, warm, concurrent and offline builds under [PNP #23](https://github.com/Dockpipe-Industries/pnp/issues/23). Record bytes fetched, cache hits, peak disk and elapsed time.

## Standalone public registry

Use a static HTTPS layout that also works on a private mirror. The following paths are illustrative.

```text
v1/index.json
v1/packages/pnp/<version>/manifest.json
v1/packages/pipeserve/<version>/manifest.json
v1/blobs/sha256/<digest>
```

Each immutable version manifest binds the name, version, dependency requirements, supported SDK versions, descriptor pins and artifact digests to a verified publisher. The signed index points to immutable manifests. Define key rotation, expiration and rollback protection before enabling unattended updates. Keep mutable discovery metadata short-lived and immutable blobs cacheable by digest.

Build once in the owning repository. Authorize the publisher for its namespace, verify the release, and upload identical bytes to dedicated R2 storage and a public GitHub Release. Verify both downloads before promoting the index. Serialize index updates and reject replacement of a released version with different bytes. Retry interrupted publication idempotently. A failed promotion leaves the previous index usable.

For a public locked download, permit an approved GitHub mirror on an availability failure with the same digest. Fail closed on integrity or authorization errors. Never forward registry credentials to another host. On a bad release, mark it withdrawn for new resolutions, retain history, publish a corrected version and document how to update existing locks. Treat a compromised release separately under the [security policy](../SECURITY.md).

### Cloudflare decisions for the operator

- Choose a dedicated hostname and public release bucket. Keep staging private. Confirm DNS ownership, TLS, cache rules and the boundary between public reads and restricted publishing.
- Choose the release identity, scoped write permissions, signing key custody and recovery owner. Keep account values and secrets outside source control.
- Confirm a public GitHub destination, artifact sizes, retention and cost alerts. Rehearse restoring the catalog and blobs to another static origin before relying on R2.

## First acceptance run

Use a disposable static origin before provisioning public infrastructure. Publish both SDKs, resolve a clean consumer and repeat on another checkout with the network disabled and a populated cache. Exercise an empty offline cache, stale lock, changed file, tampered archive, conflicting version, private namespace miss, mirror outage and interrupted concurrent install. Verify that a warm build downloads nothing and that a changed target cannot reuse incompatible objects. Retain the lock diff and redacted build receipts. Public promotion follows a separate review.
