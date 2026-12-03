# PNP agent guidance

PNP owns the public network protocol, reference runtime and broker, SDKs, and conformance tests. Dockpipe and other consumers own their application behavior, storage, and deployment policy.

- Start from `dev`, work on a feature branch, and open PRs into `dev`. Maintainers promote `dev` to `staging`, then `staging` to `master` by PR.
- Use [the task router](docs/agents/index.yaml) and link the owning GitHub issue. Preserve unrelated changes.
- Author the entire first-party PNP implementation in PipeLang, including protocol, identity, authorization, routing, broker, SDK behavior, and first-party conformance code. Use explicit interop for OS APIs and established transport or cryptography libraries. Foreign-language bindings only adapt the public ABI. Keep the wire spec and normative fixtures language-independent and qualify them with an independent peer. Pin published SDK or toolchain versions. Track missing language capabilities in PipeLang with a reproducible acceptance case.
- Use domain-driven design (DDD) within each bounded context. Keep domain entities, value objects, invariants, and policy in the domain. Application services coordinate use cases through ports owned by the calling layer. Keep transport, serialization, clocks, filesystem, persistence, and native interop in boundary adapters. Keep wire DTOs and test fixtures at their respective boundaries.
- Declare one authored named type per source file, including domain entities, value objects, models, DTOs, classes, records, structs, enums, and interfaces. Match the file name to the type name. Apply the same rule to test types and adapter types.
- Prefer `pipelang build` for native PipeLang targets and DockPipe workflows for repeatable builds and CI. Reuse the installed SDK and its adapters. Introduce a separate build system or handwritten host only for a demonstrated capability gap. Document the required capability and keep protocol and test behavior in PipeLang.
- Specify compatibility, error outcomes, authorization, cancellation, and resource bounds when changing a wire contract. Verify interoperability and negative cases before claiming support.
- Keep secrets, account identifiers, deployment values, and generated outputs out of commits. Follow the [security policy](SECURITY.md) for sensitive findings.
- Report what was tested and any native-platform or interoperability checks still open. Publication and promotion follow [contributor guidance](CONTRIBUTING.md).
