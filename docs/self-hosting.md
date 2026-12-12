# Self-hosted PNP and managed deployments

**Architecture draft for [PNP #19](https://github.com/Dockpipe-Industries/pnp/issues/19) and [broker operations #21](https://github.com/Dockpipe-Industries/pnp/issues/21).** Start with one executable and a local durable store. A self-hosted installation must be usable without Cloudflare, DockPipe Cloud, Biztraak or a hosted identity provider. The same executable should support a cluster through configuration.

## Tenant and network boundaries

A deployment operates a logical broker. Each root tenant can delegate administration to child tenants recursively. A tenant owns zero or more networks. A principal can participate in multiple networks at once, including networks in different tenants.

```text
Deployment
├── Customer A
│   ├── Managed customer A1
│   │   ├── Development
│   │   └── Production
│   └── Managed customer A2
│       └── Production
└── Customer B
    └── Production
```

Use stable identifiers for tenants and networks. Names and hierarchy paths can change. Begin a personal installation with one default tenant and network. Use the same checks as a managed deployment.

- Give each child one parent. Reject cycles and enforce configurable depth, child count, network, connection and resource limits. Child allocations must fit ancestor budgets. Bound traversal and pagination. Defer subtree moves until authorization and quota changes can be made atomically.
- Delegate specific management actions within a subtree. An administrator who can create networks receives no implicit permission to read their resources. Prevent self-escalation through delegated grant management.
- Bind each session to one authorized tenant and network context. Allow concurrent sessions for other networks. Scope discovery, resource registration, admission, routing, leases, replay protection and audit records to that context. Deny cross-network access by default.
- For example, a developer with read access in A1 Development and A2 Production can connect to both. Replaying an A1 admission against A2 must fail even when both providers advertise the same resource name. Removing the A1 membership must leave A2 usable.

## Identity and product ownership

[DockPipe Cloud #42](https://github.com/Dockpipe-Industries/dockpipe-cloud/issues/42) owns customer accounts, invitations, membership administration and the list of networks offered to a user. Cloud maps those decisions into scoped PNP memberships and grants. PNP checks current authority at discovery and admission. Self-hosted operators can provision the same policy locally. Billing and plan selection stay with Cloud.

Offer an optional OIDC integration for people. Map a validated issuer and subject to a stable principal under an explicit tenant policy. Define audience, expiry, renewal and removal behavior before enabling it. Never infer a grant from an email address or tenant label. Keep [workload identity](https://github.com/Dockpipe-Industries/pnp/issues/22) independent of interactive sign-in.

The [NET-201 preview](specs/net-201-identity-and-discovery-wire.md) uses operator-provisioned mutual TLS and broker-scoped principals. Keep its frames and fixtures unchanged. Isolate the preview to one configured context. Before sharing a broker across networks, specify a negotiated profile binding the context to authenticated sessions and provider admission. Reject unsupported contexts without downgrading to a default network. Specify indistinguishable denials for inaccessible and unknown resources, revocation deadlines, cancellation and bounded queues. Qualify with a separate peer before claiming interoperability.

## Scaling one logical broker

| Mode | State and routing | Required evidence |
| --- | --- | --- |
| Standalone | One process owns sessions and persists identity, policy and configuration locally. | Restore a backup and reconnect without accepting stale admissions. |
| Cluster | Replicas share authoritative policy and a directory of session owners. Route to the current owner using expiring leases and monotonically increasing ownership generations. | Connect client and provider through different replicas. Lose a replica, reject stale owners and recover without duplicate execution. |
| Regional expansion | Define replication lag, write authority, recovery objectives and data placement per deployment. | Partition a region, revoke access and demonstrate safe recovery before enabling multi-region writes. |

Keep live connections local to their owner. When authority cannot be confirmed, refuse new admissions and renewals. Bound existing work by the negotiated lease. Acknowledge revocation only after stale authorities can no longer renew it. Surface uncertain outcomes when a disconnect races completion. Never automatically replay a side effect. Test per-tenant saturation, bounded retries, cancellation and failover. Federation between independent brokers remains [NET-501](https://github.com/Dockpipe-Industries/pnp/issues/9).

## Deployments and ownership

1. Publish a standalone quickstart and reusable Terraform modules under `deploy/terraform/` in PNP. Begin with `examples/digitalocean/standalone`. Pin providers and released broker artifacts. Document inputs, outputs, state, backup, upgrade, rollback, teardown and expected billable resources.
2. Add a DigitalOcean cluster example after the coordination and persistence contracts are proven. Include load balancing, health checks, replica replacement and a restore exercise. Validate plans and run disposable deployment tests separately from production.
3. Keep Cloudflare tunnelling and replication optional and independently selectable. Document TLS termination, peer authentication, payload visibility and consistency for each adapter. Prove the direct route with those adapters disabled. A tunnel alone provides no broker state replication.
4. DockPipe Cloud owns its own standalone deployment configuration, credentials, state and operations. Consume versioned PNP modules from its repository. Keep Biztraak integration deferred. Registry infrastructure belongs to the [PipeLang registry proposal](package-distribution.md).

Author first-party runtime, SDK, tooling and conformance in PipeLang. Use DockPipe workflows for builds and validation and Terraform for infrastructure. Keep provider details outside the wire contract.
