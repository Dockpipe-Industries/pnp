# NET-102 — PNP extraction and rollback plan

**Review draft, 2026-11-29.** Jamie’s approval of this plan is pending. The approved [NET-101 inventory](net-101-network-inventory.md) is frozen at `ed5634affd51c41cac5c3f8efc8dc6884d6ce78f`. This document proposes release boundaries, observable requirements and qualification gates. Wire encodings, final version assignments and artifact identities are deliverables of the linked specifications and preview. [PNP #2](https://github.com/Dockpipe-Industries/pnp/issues/2) · [NET-101 review decision](https://github.com/Dockpipe-Industries/pnp/issues/1#issuecomment-7253223412)

## Select one self-hosted route

Use a new single PNP broker and one registered DockPipe repository host, with one opted-in DockPipe workspace. An authenticated application client and the resource-host adapter each establish a TLS connection to that broker. Use application-level frames over TLS/TCP for negotiation, discovery, read requests, responses and cancellation. The broker terminates both TLS connections and can see routed payloads. The two endpoint connections use separately provisioned and verified principals. The broker is inside the pilot’s trust boundary. The repository host handles Git through the existing native adapter, with repository credentials, paths, subprocesses and locks staying on that host. Propose manually provisioned mTLS credentials under a disposable private CA for Linux x86-64 as the first qualification environment. Map the verified client and provider credentials to separate configured principals and verify the broker name and trust root. #3 specifies the proof and stable identity mapping. Use a test repository and an explicitly configured private broker endpoint.

Release #19 independently against a bounded synthetic read provider and an independent peer. #20 qualifies resource admission at both broker and host before the route can serve a real repository. DockPipe #256 is the first product witness. Keep Git mutations, workflow execution, browser and desktop relays, provider-managed hosting, transparent target failover and federation outside this preview. PipeServe follows with one internal application read after the DockPipe witness. [PNP #19](https://github.com/Dockpipe-Industries/pnp/issues/19) · [PNP #20](https://github.com/Dockpipe-Industries/pnp/issues/20) · [DockPipe #256](https://github.com/Dockpipe-Industries/dockpipe/issues/256)

## Dependencies and delivery gates

Each arrow means the destination requires the source evidence. Product offline baseline work can run alongside the PNP foundation.

```mermaid
flowchart TD
    inventory["NET-101 approved inventory"] --> review["NET-102 boundary approval"]
    review --> identity["#3 preview identity and negotiation"]
    review --> messages["#4 preview request, cancellation and flow control"]
    identity --> preview["#19 pinned runtime, broker and SDK"]
    messages --> preview
    preview --> grants["#20 exact grant and provider checks"]
    preview --> recovery["#21 broker operations and recovery"]
    inventory --> baseline["DockPipe #256 offline native baseline"]
    baseline --> pilot["DockPipe #256 opted-in remote Git"]
    grants --> pilot
    pilot --> cutover["DockPipe #257 mixed-version and rollback rehearsal"]
    recovery --> cutover
    pilot --> pipepilot["PipeServe #14 internal manifest lookup"]
    grants --> pipepilot
    installed["PipeServe #12 installed app proof and qualified request scope"] --> pipepilot
```

| Gate | Evidence to release or proceed |
| --- | --- |
| Preview | #3 and the required subset of #4 define interoperable messages. #19 publishes one supported wire revision, referenced TLS policy, SDK and broker versions, public ABI, supported OS and architecture, and exact toolchain, transport-library and artifact provenance. Qualify from a clean build, an installed-artifact PipeLang consumer, an installed-artifact C++ consumer, and an independent wire peer. |
| Resource admission | Before repository access, #20 proves filtered discovery, exact binding at both enforcement points, renewal rules, revocation and bounded teardown. DockPipe’s workspace and access-policy prerequisites in #256 also apply. |
| Product and rollback | #256 demonstrates an opted-in read with matched native output and captured identity. #21 demonstrates reference broker recovery before #257 qualifies mixed installed versions and rollback. #257 records its own approval, rehearsal and artifact pins. |
| Later qualification | #5 completes publication and current/previous wire compatibility. #6–#8 extend grants, connectivity and target resolution. #16 combines single-broker evidence and #17/#9 govern federation. PostgreSQL issuance remains with #22/#18. |

## Package, ABI and state ownership

Package names below are proposed logical boundaries. The direction of dependency should be SDK and broker to runtime to protocol. Release the packages together for #19 and give consumers a public SDK entry point.

| Boundary | Owner and contents |
| --- | --- |
| `pnp.protocol` | PipeLang message types and codec, framing validation, negotiation, identity and grant-binding representations, and structured wire errors. The published specification and wire vectors use language-independent formats and contain no product DTO dependencies. |
| `pnp.runtime` | PipeLang identity/session verification, cancellation, deadline handling, bounded frame I/O, dispatch and flow control. Use explicit interop for sockets, clocks, randomness, credential storage and established TLS/crypto libraries. Platform adapters expose primitives and owned results. Routing, transcript interpretation and access decisions live in PipeLang. |
| `pnp.broker` | PipeLang broker process and bounded registry, filtered discovery, grant admission, revocation and session lifecycle. The broker owns PNP route trust, configuration, grant revision and redacted admission records. |
| `pnp.sdk` and native binding | PipeLang client and provider registration surfaces, typed results, handles and request scope. Expose the minimum versioned C-compatible ABI exercised by the preview C++ binding. The binding delegates to the same SDK. A standalone C package and later language adapters have their own release gates. Incompatible ABI is rejected before connection. Define opaque handles, buffer ownership and release at the allocating boundary, callback context and exactly one terminal completion. After close is acknowledged, no callback may access caller-owned state. Define cancellation while a callback is queued or running. Exceptions and foreign pointers must remain within the applicable ABI adapter. |
| Conformance | PNP owns the language-independent fixtures and independent-peer evidence. The first-party test clients exercise the shipped SDK. The independent peer exercises the wire directly and supplies separate evidence from the public C++ binding. |
| Consumer adapters | DockPipe owns workspace route selection, OS operator unlock, machine/guest enrollment UX, product policy inputs, Git and workflows. PipeServe owns its inbound HTTP/TLS application composition and application results. Providers own resource registration inputs, local authorization and data semantics. |

**State split.** Give the PNP broker its own state root, credentials, service identity, endpoint and versioned format. Keep DockPipe’s `broker.json`, pairing and operator authority, access policy, workflow jobs, bundle/result stores, interruption acknowledgements and mutation receipts with the legacy service. The PNP preview has no migration or dual writes of those records. DockPipe owns any selected workspace and retained review context.

Persist the PNP trust configuration, registered resource bindings, grant revisions and revocation information independently of live sessions. Startup rejects unsupported state and fails closed when current policy cannot be established. A restart creates a new broker session epoch, invalidates old leases and never resumes pending reads automatically. A restore must demonstrate that it preserves every acknowledged revocation before admitting work. If that cannot be established, keep PNP admission closed until authority and grants are reconciled. #21 owns crash consistency, backup verification, rotation and state-format upgrade and downgrade evidence. [PNP #13](https://github.com/Dockpipe-Industries/pnp/issues/13) · [PNP #21](https://github.com/Dockpipe-Industries/pnp/issues/21)

## Preview behavior and limits

1. Authenticate the endpoint, negotiate a mutually supported wire version and validate mandatory capabilities before discovery. The preview advertises one exact wire version. Unsupported versions, unknown mandatory capabilities and untrusted peers fail before admission. Optional extensions may be ignored only where the reviewed wire contract declares that safe. Product build, wire version, ABI version and broker state version are separate pins.
2. Discovery returns only resources visible to the authenticated client. Grant checks bind the caller principal, registered logical resource, repository-owning host identity, enrollment incarnation, exact repository root ID, read operation and current policy revision. The provider canonicalizes its own resource mapping and independently checks the binding and local policy before executing. Callers never supply a host filesystem path. A changed workspace selection cannot retarget an admitted request.
3. Each request has an operation ID and immutable request digest bound to the principal, target, payload and admission deadline. Scope request IDs to the authenticated session epoch and an increasing per-session ordinal. Assign the ordinal in the session’s ordered outbound queue so concurrent callers cannot send a later new operation ahead of an earlier one. A same-session duplicate with the same digest can return the existing outcome or attach to the existing operation within its original budget. A changed request under the same ID is rejected. The broker records the admission and reserves capacity atomically before dispatch, and the provider accepts one execution per admitted request. Keep a high-water mark for admitted ordinals for each active session. If an ordinal at or below that mark has no retained record, reject it without dispatch. Old session epochs cannot be used to start work. Reconnect requires fresh discovery and explicit new user intent after outcome reconciliation. The SDK never resubmits an uncertain read silently.
4. Forward the remaining deadline and cancellation across SDK, broker and provider. Each hop uses a local monotonic timer and clamps to the smaller remaining allowance. Cancel before dispatch prevents execution. After dispatch, stop output and signal the provider. Use confirmed cancellation only after provider stop and cleanup are acknowledged. A deadline or broker loss can end the client wait while provider completion remains unknown. Late results are discarded. Revocation stops new admission at acknowledgement and affected active work loses authority within the lease bound even during link loss. The provider must be able to stop the actual Git work at that bound before qualifying.
5. A terminal result carries the admitted operation ID and binding. Surface success, cancelled, deadline exceeded, denied, stale binding, unavailable, incompatible, invalid, resource exhausted and unknown outcome distinctly through the SDK and product adapter. Return the same external denial for unlisted resources and inaccessible resources when distinguishing them would reveal information. Report protected audit details to the owning boundary through redacted diagnostics.

The following values are proposed preview caps for approval. #4 defines the byte accounting and #19/#20 measure the bounds end to end. A fixture that exceeds a cap must fail explicitly or use a typed continuation preserving the same resource and snapshot. Silent truncation is a failure.

| Resource | Proposed cap and behavior |
| --- | --- |
| Frame and operation | 64 KiB framed payload, 64 KiB encoded read request and 1 MiB encoded response per operation. Artifacts contain no Git credentials or local paths. Large diffs and history use bounded product pages and preserve rename, binary and snapshot semantics. |
| Time and revocation | 15 s default and 30 s hard request deadline, including queue and provider work. A renewable provider admission lease is at most 2 s from issuance. Issue no renewal after revocation and require fresh policy at renewal. Count remaining lease budget conservatively at the provider, including transit. Anchor the provider’s lease timer before it requests admission or renewal, so a delayed lease reply cannot extend authorization. Bind the reply to that request and its policy revision. Revoke, disconnect or exhaust the lease and stop provider work within the measured bound. |
| Concurrency and buffering | 16 connections per broker including pending handshakes, a 5 s handshake deadline, 4 live reads per principal and 16 live reads broker-wide. Allow one outstanding request per exact operation ID. Bound transport and application buffering to two 64 KiB frames per direction per live read at each hop. Use flow control and backpressure under a slow reader. Reject excess admission with resource exhausted, with no unbounded wait queue. Cap the pilot at 16 resources, 64 grant entries and 64 retained operation records per principal. Retain request outcomes for the maximum request lifetime, reject instead of prematurely evicting a still-replayable entry, and invalidate the replay scope when its session closes. |

## Caller adapters and compatibility policy

Legacy means the corresponding NET-101 DockPipe route and state format. Freeze `0.6.41` source `eef1e3f58bb10f2b75ec4b57f14c7c6660ac9e07` for CLI, Desktop and worker evidence. Record exact later installed builds and UI/CLI combinations during product qualification. The Mobile candidate requires a committed revision and installed test input before making a compatibility claim.

| Combination | Route decision and required check |
| --- | --- |
| Legacy CLI, Desktop or worker with a compatible legacy service | Preserve the selected `/v1/*` route, feature schema and existing authenticated discovery behavior. Exercise allowed read, sibling denial, running job, historical receipt and legacy discovery fixture against the exact artifacts. An older product combination with insufficient exact authorization is ineligible. |
| Pilot Desktop and its supported operator CLI with legacy worker/service | Default to legacy under the same compatibility and policy checks. A mixed or missing operator CLI must fail clearly if it cannot express the selected route or exact resource. Confirm that a mismatch creates no request on the other route. |
| Pilot Desktop and operator CLI with pinned PNP broker and repository-host adapter | Enable for exactly one workspace with an explicit operator opt-in. Use the public SDK from the product adapter and preserve the application Git contract. Compare status, branch, history, staging, rename and binary cases, progressive diffs and cancellation with the offline/native fixture. Carry route, host and root in the captured review context. |
| Legacy broker endpoint or unqualified worker on the PNP route | Refuse an unknown or incompatible endpoint, stale target or missing provider capability before admission. A legacy-only worker can keep processing its own legacy jobs in parallel. A PNP-only registration requires a separately qualified legacy binding before enabling rollback for that workspace. |
| Mobile candidate | Leave Mobile on its scoped legacy route. Record discovery and exact-root behavior and PNP-option absence with a pinned installed Mobile fixture when available. |
| New or old PNP artifact combinations | #19 supports its published artifact combination. Compatible subsequent revisions require an explicitly published matrix and an independent current/previous peer run under #5. Do not send PNP negotiation to a legacy endpoint to infer protocol support. |

The product adapter records the selected route explicitly. Discovery may report readiness but may never change it. Failed version negotiation, denied admission, expiry, revocation, timeout, unknown outcome and broker unavailability leave the selection in place and report a typed failure. A route switch is a reviewed operator action for future requests. It never replays an in-flight operation.

## Upgrade and rollback rehearsal

**Before enabling.** Install or upgrade the PNP broker side by side using the pinned artifact and isolated state root. Register the fixed test provider and grant only the exact read. Run #19 and #20 readiness checks. Upgrade the opted-in DockPipe Desktop/CLI and resource adapter while the legacy service continues to run. Prove the operator can still access the same exact repository under current legacy policy. Capture the baseline route and configuration revision, accepted artifact hashes, principal/target/resource references, a legacy in-flight job and an existing mutation receipt using test-only state. Obtain the preflight evidence before allowing new PNP reads.

**Cut over.** Opt in on the selected workspace and capture a receipt associating operator decision, route revision, client, broker, provider, logical root and resolved host binding. Exercise matched reads and failure cases. Record cold and warm timing, bound measurements and trace IDs. Hold a PNP read in flight and a legacy workflow in flight for the rollback exercise.

**Return to legacy.**

1. Disable new PNP submissions for the scoped workspace and apply a durable admission fence on the broker for that pilot scope. New dispatches and renewals are denied once the fence is acknowledged. If the broker is unreachable, keep the product gate closed and confirm the resource host has blocked new dispatches and renewals for that scope before waiting for the outstanding lease to lapse. Broker and provider startup must honor their persisted fence or keep the scope closed until current intent is reconciled. Track the last admitted operation IDs.
2. Drain or cancel affected PNP reads under their existing deadlines. Record terminal outcomes and provider cleanup. Reconcile unconfirmed work on the original provider using its operation ID. Preserve unresolved outcomes as unknown and never replay their IDs. If cleanup or fencing cannot be confirmed, stop the rehearsal at that boundary and keep that workspace blocked from new reads.
3. Recheck the saved legacy route under current policy. Match the registered host fingerprint/incarnation and canonical repository root to the approved binding. If legacy cannot express or satisfy the exact grant, leave the workspace disabled and require explicit operator resolution. Otherwise atomically select legacy for **new** reads and issue a fresh read from the retained review context. Preserve unrelated legacy operations and sessions.
4. Verify one execution per admitted ID, no PNP mutation, no fallback, and no late PNP result replacing a legacy result. Verify the in-flight legacy job completes and its receipts and existing mutation receipts remain readable with their original identities. Compare pairing and policy metadata before and after. Success requires the exact-scope legacy read to complete, no unresolved PNP execution or cleanup, and readable legacy state. A blocked route is the expected result when exact policy or cleanup cannot be proven. Retain redacted traces, hashes, timestamps, outcome and evidence links.

**Broker recovery is a separate action.** The normal rollback changes workspace routing without downgrading either broker or restoring any legacy state. If an older PNP binary cannot read current PNP state, do not start it on that state or use an old snapshot as authority for grants. Follow the #21 recovery procedure and revalidate revocation history before reopening admission. Escalate to operator review when revocation history, exact binding or execution outcome cannot be proven. [DockPipe #257](https://github.com/Dockpipe-Industries/dockpipe/issues/257) · [PNP #21](https://github.com/Dockpipe-Industries/pnp/issues/21)

## PipeServe second consumer

Propose one immutable release-manifest JSON read from a disposable mirror of the DockPipe package publisher’s release manifest. Use the candidate comparison from NET-101, with the existing HTTPS importer read from the immutable manifest path as the baseline. Confirm the provider, actual legacy call path and exact input digest at review. The pilot reads one registered manifest resource, with a stable provider identity and a dedicated PipeServe application principal and read grant. The manifest provider owns metadata, access enforcement and response bytes. The inbound HTTP peer identity does not become an outbound principal without a separately reviewed delegation contract.

Keep the SDK in the PipeServe consumer composition root. Qualify the installed application port and a request scope that passes the remaining deadline and cancellation through the app layer. Return the typed downstream outcome and compare baseline versus PNP content digest, response bounds, setup steps, credentials and request overhead. Choose a manifest whose translated response fits the installed PipeServe 64 KiB body budget. Exercise an over-limit result without returning partial content. Rehearse an explicit return to the existing application lookup. Public HTTP/HTTPS delivery stays on its existing application path. [PipeServe #14](https://github.com/Dockpipe-Industries/pipeserve/issues/14) · [Installed app proof](https://github.com/Dockpipe-Industries/pipeserve/issues/12) · [Request scope](https://github.com/Dockpipe-Industries/pipeserve/issues/11)

## Language SDK roadmap

The first preview supports PipeLang and C++. Python is the first managed binding once a real consumer is ready. The [SDK roadmap and maintenance assessment](../sdk-roadmap.md) keeps the remaining languages open for longer-term decisions after measuring Python’s maintenance cost. The core protocol and SDK behavior remain in PipeLang, and independent wire implementations retain their separate conformance path.

## Evidence and approval

| NET-102 acceptance | Review evidence in this draft | Implementation evidence to collect |
| --- | --- | --- |
| Dependency graph and compatibility policy | Release gates, selected route, numeric caps, explicit negotiation and version matrix | Pinned #19 artifact and independent wire receipts, #20 denial and revocation results, #5 current/previous wire matrix |
| Current adapters, upgrade and rollback | Legacy and pilot route table, preflight, scoped fence, drain, preserve and switch procedure | #256 parity report and #257 isolated native rehearsal with explicit Linux, macOS and Windows dispositions and pinned Mobile evidence or an explicit coverage gap |
| Runtime, broker, SDK and conformance ownership | Package dependency direction, ABI, native interop, provider and state boundaries | Authored source inventory, clean build, published SDK consumer proofs, independent peer and #21 recovery receipt |

Use three minimal evidence probes before declaring a missing PipeLang capability. First, exchange a binary frame with embedded NUL and non-UTF-8 bytes over the selected TLS transport, with a blocked reader and bounded cancellation. Second, cancel a pending read across the public C++ ABI and prove one terminal callback and release of owned buffers. Third, propagate a parent deadline through a PipeServe test handler to a synthetic downstream provider and verify typed completion and cleanup. Use pinned tools and a separate independent wire peer where applicable. On a reproducible language/toolchain failure, file a focused PipeLang issue with exact versions, minimal fixture, observed result and acceptance result, then link it to the owning slice. A failing product adapter or provider remains with its owner. No missing language capability has been established by this draft.

**Review requested.** Confirm the one self-hosted route, package and state boundaries, preview limits, exact-grant and rollback gates, and the proposed PipeServe comparison or its replacement. Record the decision and required revisions on [PNP #2](https://github.com/Dockpipe-Industries/pnp/issues/2) before implementation.
