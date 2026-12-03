# Contributing to PNP

Create a feature branch from `dev` and open a pull request into `dev`. Link the issue, explain behavior changes, and list the verification you ran. Maintainers promote by pull request from `dev` to `staging` and from `staging` to `master`.

Use this repository for protocol specification, reference runtime and broker, SDKs, and conformance. Keep Dockpipe integration and Cloud operations in their owning repositories. Track a story once in its owning repo and link it to related work or the shared GitHub Project.

Wire changes should describe compatibility and failure handling. Review identity and grants, replay behavior, version negotiation, and resource limits where relevant. Treat sensitive bugs under the [security policy](SECURITY.md).

## Tests and CI

Run `dockpipe --workflow-file workflows/check/config.yml` before opening a pull request. The Linux CI job runs the same entry point on pull requests and pushes to `dev`, `staging` and `master`. The current checks cover the DockPipe workflow and normative fixture integrity. Add each new PipeLang suite to CI in the same pull request that introduces it.

Use a PipeLang unit test when it proves the same behavior and failure outcome as an integration test. Use deterministic inputs and a fake monotonic clock to check deadline logic, cancellation and cleanup. Exercise real sockets, processes, the installed ABI or an independent peer when the behavior depends on that boundary.

Every test needs a behavior assertion, a timed assertion with a justified budget, and an explicit outer timeout. Assert the operation's completion and outcome within the budget with a monotonic clock. Pass remaining time into waits, I/O and child operations. Bound setup and cleanup as well as the body, and keep an independent watchdog for a hung test process. Use readiness signals and controlled time to advance tests. Report elapsed time, budget and failure context so slow tests can be investigated in CI.
