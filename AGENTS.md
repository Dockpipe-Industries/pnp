# PNP agent guidance

PNP owns the public network protocol, reference runtime and broker, SDKs, and conformance tests. Dockpipe and other consumers own their application behavior, storage, and deployment policy.

- Start from `dev`, work on a feature branch, and open PRs into `dev`. Maintainers promote `dev` to `staging`, then `staging` to `master` by PR.
- Use [the task router](docs/agents/index.yaml) and link the owning GitHub issue. Preserve unrelated changes.
- Author the entire first-party PNP implementation in PipeLang, including protocol, identity, authorization, routing, broker, SDK behavior, and first-party conformance code. Use explicit interop for OS APIs and established transport or cryptography libraries. Foreign-language bindings only adapt the public ABI. Keep the wire spec and normative fixtures language-independent and qualify them with an independent peer. Pin published SDK or toolchain versions. Track missing language capabilities in PipeLang with a reproducible acceptance case.
- Specify compatibility, error outcomes, authorization, cancellation, and resource bounds when changing a wire contract. Verify interoperability and negative cases before claiming support.
- Keep secrets, account identifiers, deployment values, and generated outputs out of commits. Follow the [security policy](SECURITY.md) for sensitive findings.
- Report what was tested and any native-platform or interoperability checks still open. Publication and promotion follow [contributor guidance](CONTRIBUTING.md).

## Dependent pull or merge requests

Use the curated `dorkpipe-pr-stacks` skill to verify the chain, number its layers,
and show the final landing branch. If the skill is unavailable locally, read the
[pinned DorkPipe skill source](https://github.com/Dockpipe-Industries/dorkpipe/tree/93bfd6ee9173e47652f815d5729bf4ad69e0bb0b/packages/dorkpipe/resolvers/dorkpipe/assets/skills/dorkpipe-pr-stacks).
