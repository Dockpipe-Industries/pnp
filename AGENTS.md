# PNP agent guidance

PNP owns the public network protocol, reference runtime and broker, SDKs, and conformance tests. Dockpipe and other consumers own their application behavior, storage, and deployment policy.

- For an independent pull request or the bottom pull request of a stack, branch from `dev` and open the pull request into `dev`. For each upper pull request in a linear stack, branch from and target the source branch of the pull request immediately below it. Maintainers promote `dev` to `staging`, then `staging` to `master` by PR.
- Use [the task router](docs/agents/index.yaml) and link the owning GitHub issue. Preserve unrelated changes.
- Preserve blank lines between logical sections. Do not compress or remove spacing that aids readability.
- Author the entire first-party PNP implementation in PipeLang, including protocol, identity, authorization, routing, broker, SDK behavior, and first-party conformance code. Use explicit interop for OS APIs and established transport or cryptography libraries. Foreign-language bindings only adapt the public ABI. Keep the wire spec and normative fixtures language-independent and qualify them with an independent peer. Pin published SDK or toolchain versions. Track missing language capabilities in PipeLang with a reproducible acceptance case.
- Use domain-driven design (DDD) within each bounded context. Keep domain entities, value objects, invariants, and policy in the domain. Application services coordinate use cases through ports owned by the calling layer. Keep transport, serialization, clocks, filesystem, persistence, and native interop in boundary adapters. Keep wire DTOs and test fixtures at their respective boundaries.
- Declare one authored named type per source file, including domain entities, value objects, models, DTOs, classes, records, structs, enums, and interfaces. Match the file name to the type name. Apply the same rule to test types and adapter types.
- Prefer `pipelang build` for native PipeLang targets and DockPipe workflows for repeatable builds and CI. Reuse the installed SDK and its adapters. Introduce a separate build system or handwritten host only for a demonstrated capability gap. Document the required capability and keep protocol and test behavior in PipeLang.
- Specify compatibility, error outcomes, authorization, cancellation, and resource bounds when changing a wire contract. Verify interoperability and negative cases before claiming support.
- Keep secrets, account identifiers, deployment values, and generated outputs out of commits. Follow the [security policy](SECURITY.md) for sensitive findings.
- Report what was tested and any native-platform or interoperability checks still open. Publication and promotion follow [contributor guidance](CONTRIBUTING.md).

## Dependent pull or merge requests

Use the curated `dorkpipe-pr-stacks` skill to verify the chain, number its layers,
and show the final landing branch. If the skill is unavailable locally, read the
[pinned DorkPipe skill source](https://github.com/Dockpipe-Industries/dorkpipe/tree/67efed78ef0daf09a79490d6a5128b757d568257/packages/dorkpipe/resolvers/dorkpipe/assets/skills/dorkpipe-pr-stacks).

## Parameter wrapping and method documentation

- When a method or function declaration wraps, keep the first parameter on the
  declaration line. Put each remaining parameter on its own line, indented one
  level from the declaration. Follow language syntax and any required formatter.
- Document public types, constructors, methods, functions, and executable
  entry points in source, tests, adapters, and build tools. Use the language's
  documentation syntax, such as Doxygen comments in C++.
- In PipeLang, place a contiguous block of `///` XML documentation immediately
  above the declaration. Use `<summary>` for the contract, `<param name="…">`
  for each parameter using its exact declared name, and `<returns>` for methods
  that return a value. Omit `<returns>` on constructors and void methods.
  Use `<remarks>` for additional constraints. Plain `///` prose is insufficient.
- Explain the caller's contract, including meaningful inputs, results, resource
  limits, cancellation, and failure behavior. Document fields whose units,
  encoding, or constraints are unclear from their names. Document private
  helpers when callers rely on a deadline, side effect, or failure condition.

## Structured data and JSON

Apply this rule to authored code, tests, fixtures, and build tooling.

- Use typed request, response, and configuration models for structured data.
  Serialize and parse them through the language's standard library or the
  repository's existing codecs.
- In PipeLang, use `json(...) Record` and the generated codecs for stable
  schemas. Use `JsonNode` for genuinely dynamic payloads and the SDK JSON
  writer for dynamic structures.
- Use serializers or codecs to produce JSON. Compare decoded values in tests.
  Never assemble JSON through string concatenation, interpolation, or
  handwritten escaping outside intentional raw test fixtures.
- Tests may use or generate raw JSON when they deliberately exercise malformed
  input, exact wire bytes, protocol framing, or a size or streaming limit.
  Document the property or threshold under test and why the fixture needs
  control of the raw input.

## External Code Reviews

- Always create pull requests in draft mode.
- Never mark a pull request as ready for review.
- Never trigger CodeRabbit reviews or re-reviews.
- Address existing CodeRabbit findings when instructed.
- Only a human may authorize an external review.
