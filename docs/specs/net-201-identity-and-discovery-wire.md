# NET-201 — PNP preview identity and discovery wire contract

**Review candidate, 2026-11-29.** This document defines the proposed preview control protocol for one self-hosted broker and authenticated clients and providers. The [approved extraction boundary](net-102-extraction-and-rollback.md) selects the route. **MUST**, **MUST NOT** and **MAY** specify behavior within this candidate. The numbers and ALPN name below are draft assignments for review. Record the approved values in the preview artifact manifest. The first-party codec, negotiation and policy are authored in PipeLang. The contract and fixtures are usable independently of the PipeLang runtime, C++ ABI and DockPipe. [PNP #3](https://github.com/Dockpipe-Industries/pnp/issues/3) · [PNP #13](https://github.com/Dockpipe-Industries/pnp/issues/13) · [PNP #19](https://github.com/Dockpipe-Industries/pnp/issues/19)

## Transport and pairing

The client and resource provider separately connect over TCP to an explicitly configured broker. Use TLS 1.3 with mutually authenticated X.509 certificates and the exact ALPN identifier `dockpipe-pnp-control` (ASCII, case-sensitive). ALPN selects this protocol family. Application version selection occurs inside TLS. A preview endpoint MUST fail on missing or unrecognized ALPN. Disable early data, resumption and post-handshake authentication in this profile. Parse PNP bytes only after authentication succeeds. Register or otherwise resolve the ALPN identifier’s deployment status before general publication. [TLS 1.3, RFC 9846](https://www.rfc-editor.org/rfc/rfc9846.html) · [ALPN, RFC 7301](https://www.rfc-editor.org/rfc/rfc7301.html)

Pairing in this profile means **operator-provisioned trust followed by a verified connection**. Enrollment, key issuance and guest claims are outside this control profile. Operators provision a private CA trust anchor, the broker’s expected DNS identity and approved leaf-certificate fingerprint, and one approved credential per client or provider principal. The broker credential table maps the SHA-256 hash of the exact leaf DER bytes to a stable principal and exactly one role. Providers and clients MUST validate the broker certificate path, time validity, server-auth usage, configured DNS reference identifier and leaf fingerprint. The broker MUST validate client certificate path, time validity, client-auth usage and exact credential-table membership. TLS proof of key possession is required in both directions. A CA-trusted but unmapped peer is rejected before a PNP frame is sent. An endpoint MUST close when an active credential expires or is withdrawn, and MUST recheck current credential authorization before new admission or lease renewal. [PKIX, RFC 5280](https://www.rfc-editor.org/rfc/rfc5280.html) · [Service identity, RFC 9525](https://www.rfc-editor.org/rfc/rfc9525.html)

A principal is scoped by the configured broker identity. Certificate renewal MAY preserve the principal through an operator-approved replacement of its credential mapping. It MUST retire connections using the old mapping. A provider incarnation identifies one enrolled installation and MUST change upon replacement of that installation. Preserve it across reconnect and legitimate certificate rotation for the same installation. A duplicate live provider session for the same principal and incarnation MUST NOT take over the existing session. Do not infer continuity from a DNS name, resource label, certificate subject or workload’s parent host.

The broker is inside the preview trust boundary. It authenticates both TLS hops and sees the application payload. The provider authenticates the broker as the sender of an admission claim and independently decides whether to honor its exact binding. TLS identities, broker and principal identifiers, provider incarnations, resource instances and live session IDs are distinct. #22 owns local workload bootstrap, agent authentication and issuer policy. An issuer or hosted product can map its own identities to a PNP principal under a separate reviewed profile. [PNP #22](https://github.com/Dockpipe-Industries/pnp/issues/22)

## Control frames and values

All header fields are unsigned. Read this eight-octet header from the TLS byte stream. TCP reads and TLS records can split or coalesce any part of a frame.

| Offset | Size | Meaning |
| --- | --- | --- |
| 0 | 4 octets | Payload length in network byte order, excluding the header. |
| 4 | 1 octet | Frame kind. |
| 5 | 1 octet | Flags. The control kinds below require zero. |
| 6 | 2 octets | Reserved. Require zero. |

A frame payload MUST be between 1 and 65,536 octets. Control frames defined here are capped at 8,192 octets. Check the header before allocating for or reading the body. Kinds `0x01` through `0x06` and `0x7f` are assigned below. Kinds `0x20` through `0x3f` are reserved for #4. Other kinds are unassigned. Before negotiation and registration permit only the state transitions below. After negotiation, a kind reserved for another story still requires its reviewed message definition and an allowed state. A base-profile receiver MUST reject unassigned kinds.

Control payloads are **one UTF-8 JSON object** with no BOM. No leading or trailing bytes other than RFC 8259 JSON whitespace. Reject invalid UTF-8, unpaired escaped surrogates, duplicate keys after decoding escapes, unknown keys and wrong member types. All named members are required unless marked optional. Keys and enum values compare case-sensitively. No `null`, floats or booleans are used. Integers use only decimal digits with no leading zero, except `0` itself. Apply limits before exposing parsed data or acting on it. Control objects nest at most five container levels, counting the root as one. Sender member order and JSON whitespace have no semantic effect. [JSON, RFC 8259](https://www.rfc-editor.org/rfc/rfc8259.html)

| Value type | Definition |
| --- | --- |
| `token` | 1–64 decoded ASCII characters, first and last alphanumeric, interior from `a-z0-9._-`. First and last use lowercase ASCII letters or digits. Used for operator-assigned identifiers and operation/extension names. Case folding, Unicode normalization, wildcards and implicit defaults are forbidden. |
| `opaque128` | Exactly 32 lowercase hexadecimal characters, excluding all-zero. A broker session ID is generated from 128 cryptographically random bits, rejecting zero and a collision in the active set. Never reuse a session ID deliberately. |
| `number` | Integer in 1 to 4,294,967,295 inclusive, unless a smaller range is listed. Ties and wraparound are forbidden for advancing IDs and revisions. A session ends before its control ID would wrap. Persisted grant or policy sequences fail closed before exhaustion. |
| `versions` | Array of 1–8 distinct `number` values in strictly increasing order. The preview supports exactly `1`. |
| `extensions` | Array of up to 16 unique `token` values in ascending ASCII order. An extension ID identifies one revision of an extension. The preview defines zero extensions. |

The broker closes on a malformed or truncated frame and discards any partial operation. For a complete header with invalid length, flags, reserved bytes or kind, validate before body allocation and apply the fatal-error rule below. A truncated header, EOF inside a body or TLS failure requires close without a PNP reply. TLS and TCP segmentation never add message boundaries. #4 owns the binary operation payloads, their own frame rules and flow control. [PNP #4](https://github.com/Dockpipe-Industries/pnp/issues/4)

## Negotiation and session state

After TLS, the initiator sends exactly one `hello`. The broker responds with `welcome` or a fatal error. The broker selects the highest mutually offered version at or above both peers’ configured version floors, subject to the mandatory extensions for that version. The initiator MUST omit versions below its local floor from its offer. The preview’s floor and only supported version are 1. In later revisions, each mandatory requirement is bound to the selected version’s definition and advertised capabilities. If no intersection meets both floors, return `incompatible_version`. If the selected version cannot meet mandatory extensions, return `unsupported_extension` and close. Do not select a lower version in response to a mandatory extension failure.

The negotiated extension set is the mutually supported subset selected by the broker and MUST include all requirements for the version and both peers. The client MUST reject a selection outside its offer or below its floor, missing required extension, unexpected identity, or role mismatch. The broker MAY ignore an unknown optional offered ID. An optional ID alone grants no permission and changes no behavior. A revision needing new semantics MUST negotiate its defined extension or wire version before using additional fields, kinds or state transitions. Reject an invalid `welcome` with fatal `invalid_message`. A failed handshake MUST NOT trigger fallback to a weaker version, a different route or a legacy endpoint.

| State | Allowed initiator traffic | Success transition |
| --- | --- | --- |
| TLS authenticated | `hello` | Matching `welcome` opens a client-ready session or an unregistered provider session. |
| Client ready | `discover` and reviewed #4 client operations | Discovery returns `discovered`. An operation uses the reviewed #4 state machine. |
| Provider unregistered | `register` | `registered` attaches the exact advertised resources to this provider session. |
| Provider registered | Reviewed #4 provider operations | The connection serves only its registered bindings while authenticated and authorized. |
| Closing or closed | None | Retire session authority, withdraw provider availability, invalidate old operation identities and discard late traffic. No automatic reconnect replay. |

Set a 5-second TLS handshake deadline and a separate 5-second `hello`/`welcome` deadline from TLS completion. A provider has 5 seconds after receipt of `welcome` to register. A client control request has a 5-second budget from enqueue through response. Cancellation or timeout of a sent control request closes that session and discards any late reply. The receiver MUST perform no more than one locally outstanding control exchange per session. Every `register` or `discover` uses a control `id` starting at 1 and incrementing by one on that connection. Its success or recoverable error echoes the ID. Duplicates, gaps and wrong response IDs are protocol errors. Control IDs are separate from the operation IDs defined by #4. Close the connection when trust or negotiated state becomes invalid. A new connection always negotiates again and receives a fresh session ID.

## Control message registry

Direction is from the authenticated initiator to the broker unless marked otherwise. Every payload follows the closed field list in its row. There is no redundant message-name field.

| Kind | Message and direction | Payload |
| --- | --- | --- |
| `0x01` | `hello`, client/provider → broker | `role` enum `client` or `provider`, `versions`, `extensions`, `required_extensions`. The latter two use the `extensions` type, and required MUST be a subset of offered. Credential mapping determines the role. |
| `0x02` | `welcome`, broker → peer | `version` number, `extensions` selected array, `broker` token, `principal` token, `role` enum, `session` opaque128. The peer verifies broker, principal and role against provisioned expectations. |
| `0x03` | `register`, provider → broker | `id` number and `bindings` array of 1–16 Binding objects with unique resource IDs, sorted by `resource` in ascending ASCII order. |
| `0x04` | `registered`, broker → provider | `id` number and `bindings`, exact echo of the accepted list. |
| `0x05` | `discover`, client → broker | `id` number and `operation` token. Optional `resource` token narrows to one exact resource ID. |
| `0x06` | `discovered`, broker → client | `id` number and `matches`, array of 0–16 Permission objects with unique resource IDs, sorted by binding `resource`. |
| `0x7f` | `error`, either direction for a fatal error, broker → initiator for a recoverable error | `code` token from the registry below. Optional `id` number, present exactly for recoverable errors that answer a control request. |

A **Binding** has exactly `resource`, `provider`, `incarnation`, `instance`, each a token. The broker provisions one current binding per logical resource. `provider` denotes the authenticated owning principal. `instance` denotes the provider’s opaque registered resource identity, such as a binding to one canonical Git root. A host path, URL or secret is never an instance. A registration is atomic. Each entry MUST exactly match broker configuration and the provider’s authenticated identity and current incarnation. On rejection no requested resources become available. The provider MAY retry a rejected registration on the existing session with the next ID. Registration changes after success require retiring that session and establishing a new one. The broker MUST withdraw availability when the session closes or the registration or credential ceases to be valid.

A **Permission** has exactly `principal` token, `binding` Binding, `operation` token and `grant_revision` number. It describes one exact read permission. `principal` is the client’s broker-scoped principal. The broker and provider use configured policy plus provider-owned resource mapping to enforce it. Only configured exact operations are eligible. There is no wildcard, implicit permission, delegation or access inheritance. Example operation IDs are `fixture.read` for #19 and `git.status` for the DockPipe witness. Product payloads and Git action semantics remain with the owning provider.

## PipeLang member names and codec mapping

Use C#-style PascalCase for PipeLang type and member names. The codec MUST use the exact case-sensitive JSON names below for both reads and writes. Keep the mapping in the typed codec for each DTO so a source rename cannot silently change a published key. The mapping is a protocol requirement. It can be implemented with an explicit PipeLang codec until the pinned toolchain proves it can generate the same strict mapping. Generic typed codec generation is tracked separately. [PipeLang #40](https://github.com/Dockpipe-Industries/pipelang/issues/40)

| Wire DTO | JSON key → PipeLang member |
| --- | --- |
| `Hello` | `role` → `Role`, `versions` → `Versions`, `extensions` → `Extensions`, `required_extensions` → `RequiredExtensions` |
| `Welcome` | `version` → `Version`, `extensions` → `Extensions`, `broker` → `Broker`, `principal` → `Principal`, `role` → `Role`, `session` → `Session` |
| `Binding` | `resource` → `Resource`, `provider` → `Provider`, `incarnation` → `Incarnation`, `instance` → `Instance` |
| `Permission` | `principal` → `Principal`, `binding` → `Binding`, `operation` → `Operation`, `grant_revision` → `GrantRevision` |
| `Register` and `Registered` | `id` → `Id`, `bindings` → `Bindings` |
| `Discover` | `id` → `Id`, `operation` → `Operation`, `resource` → `Resource` (optional) |
| `Discovered` | `id` → `Id`, `matches` → `Matches` |
| `ProtocolError` | `code` → `Code`, `id` → `Id` (optional, required on recoverable control errors only) |

An absent optional member is omitted on encode and represented as absent on decode. JSON `null` remains invalid. Enum and token values retain their defined wire spelling. Endpoints MUST NOT accept the PascalCase names as aliases. Frame kind, length, flags and reserved bytes stay in the binary framing layer.

The outer fixture document is a separate typed input for a PipeLang test harness. It has no effect on broker negotiation or acceptance. In particular, `FixtureVersion` versions the fixture format, while `Welcome.Version` carries the negotiated PNP wire version.

| Harness DTO | JSON key → PipeLang member |
| --- | --- |
| `ControlFixture` | `fixture_version` → `FixtureVersion`, `profile` → `Profile`, `frame_encoding` → `FrameEncoding`, `setup` → `Setup`, `vectors` → `Vectors` |
| `ControlFixtureSetup` | `broker` → `Broker`, `versions` → `Versions`, `extensions` → `Extensions`, `principals` → `Principals`, `binding` → `Binding`, `grant` → `Grant` |
| `ControlFixtureGrant` | `principal` → `Principal`, `operation` → `Operation`, `grant_revision` → `GrantRevision` |
| `ControlVector` | `name` → `Name`, `state` → `State`, `peer` → `Peer`, `input` → `Input`, `output` → `Output`, `next` → `Next`, `receiver` → `Receiver` (optional), `offer` → `Offer` (optional), `resource_online` → `ResourceOnline` (optional) |
| `ControlFixtureFrame` | `kind` → `Kind`, `payload` → `Payload`, `header_hex` → `HeaderHex` (optional) |

`Principals` is a map from fixture principal IDs to roles. Entries such as `git-host` are data keys and retain their spelling. The harness reuses the `Binding` and `Hello` shapes for `Setup.Binding` and `Offer`. Keep `Payload` as raw text at the harness boundary. Re-serializing it through a DTO before sending would change the byte fixture or erase intentional invalid input such as duplicate keys. Implementation acceptance includes a mapping test for every field, typed round-trips for all valid wire DTOs and strict rejection of invalid input.

## Discovery and permission checks

The broker answers discovery only with matches for the authenticated principal, requested exact operation, current eligible registered provider session and allowed binding. When a specific resource is absent, offline, stale or hidden, reply with the same successful empty result. An ungranted operation also returns an empty result. Do not expose the full registry or return reasons for individual omissions. The result carries a snapshot of the current binding and grant revision. Advisory information from discovery MUST NOT authorize subsequent work.

#4 carries the Permission object with the operation request and in the authenticated broker-to-provider admission context. The client MUST pass back the exact discovered Permission for the selected operation. The broker MUST bind the claim to the authenticated caller, check its current exact match and live provider session, and never substitute a changed resource, incarnation or grant. The provider MUST compare the broker’s admission context against its locally authorized principal, operation, revision and canonical resource mapping before starting work. A missing or inconsistent local policy fails closed. The broker and provider MUST serialize revocation against further admission and renewal decisions. Policy and revision configuration propagation for #19/#20 uses the operator’s provisioned state, with no on-wire policy administration here.

Increment the applicable grant revision for a material change, including revocation and regrant, and never reuse an earlier revision for that permission. Persist acknowledged revocations. A revision mismatch is denied until the owner’s configured policy and broker agree. A revoked or no-longer-visible resource returns `denied`. Return `stale_binding` only if the authenticated requester still has visibility for that resource and operation and its captured binding or revision is no longer current. Return `unavailable` for a visible and still-authorized binding whose provider became unavailable after selection. Provider-internal failure details remain with the operator. #20 qualifies these checks and the safe transition during policy changes.

Admission authority is connection-scoped and expires. The preview requires a renewable lease of at most 2,000 ms. New admissions and renewals MUST stop once revocation is acknowledged. The provider MUST anchor its lease to a local monotonic time recorded before sending the admission or renewal request, apply the grant only to the correlated reply on the same authenticated provider session, and never let a delayed reply extend the interval. The provider must stop access when the lease or local authorization ends. #4 specifies request IDs, lease messages, operation deadlines, cancellation and confirmed cleanup. #20 measures the revocation bound with a disconnected provider. #21 owns durable state and recovery. [PNP #4](https://github.com/Dockpipe-Industries/pnp/issues/4) · [PNP #20](https://github.com/Dockpipe-Industries/pnp/issues/20) · [PNP #21](https://github.com/Dockpipe-Industries/pnp/issues/21)

## Structured failures and limits

On a fatal control error, if TLS is authenticated and writable, attempt to send exactly one `error` with no `id`, then close. A failure while processing an error closes silently and MUST NOT produce an error loop. TLS authentication failures produce no application reply. An unknown error code on receive closes the session and becomes a local protocol failure. An SDK MAY retain trusted redacted diagnostics locally. Never send arbitrary messages, certificate fingerprints, key details, broker paths, provider logs or grants in error payloads.

| Code | Meaning and disposition |
| --- | --- |
| `invalid_message` | Fatal. Header or control JSON invalid, wrong state/direction/role, malformed selection or invalid control sequence. |
| `incompatible_version` | Fatal. No version meets both peers’ declared support and local version floors. |
| `unsupported_extension` | Fatal. An otherwise compatible version cannot satisfy mandatory extension requirements. |
| `denied` | Recoverable on `register` with its `id` if an otherwise valid registration fails policy. #4 also uses this category for withheld authorization. |
| `conflict` | Recoverable on `register` with its `id` when an otherwise permitted registration would take over a live provider session. |
| `resource_exhausted` | Recoverable with `id` for a valid control request rejected due to a resource ceiling. At the TCP connection ceiling close excess connections before authentication. |

The preview permits 16 simultaneous TCP connections per broker, including pending handshakes, 16 registered resources and 64 grant entries. Enforce the connection cap before TLS work. Before transmission, ensure the encoded object itself fits the control cap. Maximal data values fit when encoded compactly with literal ASCII tokens. Reject oversized or invalid input without partial state updates. Do not queue unbounded replies or extend a deadline on a partial frame. A receiver MUST bound completion of an in-progress control frame to 5 seconds from its first octet, excluding any earlier or shorter enclosing deadline. Shutdown invalidates the session and cannot leave a partial registration. #4 defines the remaining 30-second operation hard cap, operation/response limits, request buffers and backpressure within the NET-102 bounds. Operation failure codes such as stale binding, unavailable, cancelled, deadline exceeded and unknown outcome belong to #4’s terminal-result format. TLS failures, unconfirmed outcomes and structured peer errors remain distinguishable in the SDK.

## Conformance and review

The [initial control vectors](fixtures/net-201-control.json) specify exact UTF-8 payload bytes, the frame construction rule, expected outcomes and synthetic provisioned state. Each vector has a fresh connection or the stated synthetic session state. The receiver defaults to the broker, a named `peer` provides the authenticated identity, and `resource_online` defaults to false. For the two client receiver vectors, the authenticated broker is `fixture-broker` and the client’s provisioned principal is `alice`. Compare JSON reply values without relying on member order or whitespace. The `session` field in a welcome vector is a valid example. An actual broker reply is equivalent if the session is a fresh valid opaque128 value. The fixtures contain no real certificates or keys. A conformance harness separately tests the TLS profile with disposable identities, including certificate expiry, credential removal, unknown peer, wrong broker name and missing ALPN. Exercise the reference broker with an independent client **and** independent provider. Also connect the reference SDK to an independent broker for the negotiation and discovery cases. The independent peer must encode and decode from this document and the fixtures, with no PipeLang SDK, C++ ABI or DockPipe implementation dependency.

| NET-201 acceptance | Evidence required |
| --- | --- |
| Independent implementation exchanges normative fixtures | Run positive hello/welcome, provider registration and exact discovery/empty sequences in both broker directions. Fragment a header/body and coalesce sequential frames. Record peer source, pinned toolchain and TLS library, command, observed frames and case results. |
| Explicit incompatibility and mandatory-extension failures | Exercise disjoint versions, unknown required versus unknown optional extensions, invalid state/framing and JSON, and client rejection of an unoffered version or unexpected principal. Verify the exact error code and close behavior and show no discovery or registration took effect on that session. |
| Wire permissions and identity | Run synthetic trust, wrong role, wrong provider, scoped discovery and wrong-operation cases. #20 adds live broker/provider admission, revision changes, revocation, lease and reassignment negatives against installed artifacts. |

This review includes a static fixture consistency check. Independent wire execution, production support and native platform qualification remain open. Review the TLS profile, draft numbers, revision and identity semantics, limits and extension behavior on [PNP #3](https://github.com/Dockpipe-Industries/pnp/issues/3) before implementation.
