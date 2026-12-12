# PNP backlog

See the [self-hosting and tenancy proposal](self-hosting.md) and [PipeLang package distribution plan](package-distribution.md). Review the network boundary before extending NET-201 and prove a locked local SDK install before public publication.

Stabilize the DockPipe broker and network baseline first, then deliver a small single-broker PNP preview. All first-party PNP implementation and conformance code is authored in PipeLang. The wire specification and normative fixtures are language-independent so a separate peer can verify interoperability. See [PNP #13](https://github.com/Dockpipe-Industries/pnp/issues/13) for the implementation boundary.

## First pull requests to dev

| Order | Pull request | Evidence to review |
| --- | --- | --- |
| 1 | Refresh the [NET-101 inventory](specs/net-101-network-inventory.md) against current DockPipe and retain the approved baseline for comparison. | Pin the installed release and current source separately. Check broker startup and recovery, pairing and scoped access, exact-root Git, worker enrollment and revocation, relay teardown, and queue and reconnect bounds. Capture the available platform evidence and list the open installed checks. File product fixes in [DockPipe](https://github.com/Dockpipe-Industries/dockpipe/issues/11). |
| 2 | Implement the NET-201 control codec in PipeLang under [PNP #3](https://github.com/Dockpipe-Industries/pnp/issues/3) after its recorded review. | Pin an available PipeLang SDK and exercise the merged [control vectors](specs/fixtures/net-201-control.json). Verify strict decoding, negotiation, structured failures and the independent-peer exchange. Verify generated codec behavior before relying on [PipeLang #40](https://github.com/Dockpipe-Industries/pipelang/issues/40). |
| 3 | Specify the read-only request subset under [PNP #4](https://github.com/Dockpipe-Industries/pnp/issues/4). Specification can proceed alongside the control review. | Specify admission, deadlines, cancellation acknowledgement, uncertain outcomes, duplicate handling and frame and queue bounds. Use the current DockPipe baseline to check the failure cases and keep general event and stream support in NET-202. |
| 4 | Deliver the single self-hosted preview under [PNP #19](https://github.com/Dockpipe-Industries/pnp/issues/19) and qualify exact grants under [PNP #20](https://github.com/Dockpipe-Industries/pnp/issues/20). | Use distinct client and provider identities and a bounded synthetic read before involving a real repository. Qualify discovery, exact admission at broker and host, revocation, stop acknowledgement and capacity. Exercise installed SDK consumers and an independent wire peer. |

The approved [NET-102 boundary](specs/net-102-extraction-and-rollback.md) keeps the legacy DockPipe broker and its state separate from the PNP preview. Start the offline [DockPipe Git baseline](https://github.com/Dockpipe-Industries/dockpipe/issues/256) in parallel. Qualify the opted-in remote Git read after #19 and #20, then use the [broker recovery evidence](https://github.com/Dockpipe-Industries/pnp/issues/21) for the [mixed-version cutover and rollback rehearsal](https://github.com/Dockpipe-Industries/dockpipe/issues/257). Use [PipeServe's manifest lookup](https://github.com/Dockpipe-Industries/pipeserve/issues/14) as the second consumer.

For the current DockPipe path, record per-operation latency and error counts under representative concurrency, with explicit ceilings for test load and state. Exercise reconnect, broker restart, an unavailable worker and grant revocation while work is active. Record queue high-water marks and whether admitted work completes, terminates, or remains uncertain. Run the load and disruption cases against disposable identities and state.

## Follow-on work

| Story | Outcome |
| --- | --- |
| [NET-203](https://github.com/Dockpipe-Industries/pnp/issues/5) | Publish the reference runtime, self-hosted broker and SDKs with installed interoperability and current/previous version evidence. The [SDK roadmap](sdk-roadmap.md) covers the PipeLang-only preview and preserves earlier binding estimates for reference. |
| [NET-301](https://github.com/Dockpipe-Industries/pnp/issues/6) | Prove filtered discovery, directional grants and revocation across broker and resource host. |
| [NET-302](https://github.com/Dockpipe-Industries/pnp/issues/7) | Qualify authenticated direct links and relay fallback under equivalent authorization rules. |
| [NET-303](https://github.com/Dockpipe-Industries/pnp/issues/8) | Define logical target resolution, failover and stable bindings for running work. |
| [NET-501](https://github.com/Dockpipe-Industries/pnp/issues/9) | Specify cross-broker trust after [single-broker qualification](https://github.com/Dockpipe-Industries/pnp/issues/16). |
| [Workload identity](https://github.com/Dockpipe-Industries/pnp/issues/22) | Specify issuer authorization and scoped credential lifecycle for the [PostgreSQL consumer](https://github.com/Dockpipe-Industries/pnp/issues/18). |
| [Cryptographic agility](https://github.com/Dockpipe-Industries/pnp/issues/28) | Review the provider boundary and baseline policy with the preview design. Qualify optional profiles after the baseline. |
| [Build disk usage](https://github.com/Dockpipe-Industries/pnp/issues/23) | Measure and cap peak and retained build disk usage for the runtime, SDKs, and conformance profiles. Add DockPipe CI reporting and a dry-run cleanup workflow. Coordinate shared tooling with [PipeLang #73](https://github.com/Dockpipe-Industries/pipelang/issues/73). |

DockPipe's reference application and PipeLang port, ForgePipe adoption, and Cloud hosting integration belong in their respective repositories. The PipeLang registry distributes the SDK independently of DockPipe packages. Network access requires separate PNP authorization.
