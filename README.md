# Infisical Gateway

## Purpose

This wrapper uses the unchanged Infisical Gateway chart 1.6.1 from Cloudsmith.
The upstream chart appVersion is 1.1.0; its default CLI image is
`infisical/cli:0.44.6`. The wrapper adds one InfisicalStaticSecret for the
enrollment token and an optional LoadBalancer Service for direct listen.
The pipeline publishes the chart to GHCR. `argo-deploy` is off, so a build
does not change the `targetRevision` in `cluster-config`.

## Before first install

1. Make sure the Infisical operator supports `secrets.infisical.com/v1beta1`.
   The shared `InfisicalAuth` named `infisical-prod-universal-auth` in `default`
   must be ready. It is managed outside this chart.
2. Make sure `/infisical/gateway` in project `k3s-ntpo`, environment `prod`,
   contains `GATEWAY_ENROLLMENT_TOKEN`. Never put the token in Helm values.
3. Use `cluster-config/apps/dev/infisical-gateway.yaml` for this environment.
   Keep the release name and namespace as `infisical-gateway`.
4. For adoption, complete the steps in **Adoption notes** before the first sync.
   Set `targetRevision` in `argo/dev/infisical-gateway.yaml` to the first CI
   version after the new repository is merged. `PENDING_CI_VERSION` is not a
   version that Argo can download.
5. Sync manually. Check the StaticSecret status, gateway readiness and PVC
   binding. A fresh install needs a valid enrollment token. Adoption uses
   the existing persisted credentials; do not remove the volume to enroll again.

## Values reference

| Value | Default | Use |
| --- | --- | --- |
| `infisical.authRef.name`, `.namespace` | empty | Shared InfisicalAuth reference |
| `infisical.projectSlug`, `.environmentSlug` | empty | Source project and environment |
| `enrollmentSecret.enabled` | `false` | Enable the StaticSecret |
| `enrollmentSecret.secretName` | `infisical-gateway-enrollment-token` | Object and target Secret name; must match the upstream reference |
| `enrollmentSecret.secretPath` | `/infisical/gateway` | Source path |
| `enrollmentSecret.recursive` | `true` | Include child paths, as live |
| `enrollmentSecret.refreshInterval` | `60s` | Source refresh interval |
| `loadBalancer.enabled` | `false` | Add Service `<release>-lb` of type LoadBalancer |
| `loadBalancer.ip` | empty | MetalLB address, set with the `metallb.io/loadBalancerIPs` annotation |
| `activeProfile` | `prod` | `prod` renders the NetworkPolicy. `dev` renders none. `global.activeProfile` wins |
| `networkPolicy.infisical.*` | `infisical`, `app: infisical-standalone`, `component: infisical` | The Infisical server pods, allowed to the listen port |
| `networkPolicy.clientCidrs` | `[]` | Client addresses outside the cluster (PAM CLI) allowed to the listen port |
| `networkPolicy.apiServer` | `port: 6443`, `cidrs: []` | API server egress (Kubernetes auth). `global.apiServerCidrs` wins over `cidrs`. Both empty: any address on the port |
| `networkPolicy.traefik.*` | `traefik`, `app.kubernetes.io/name: traefik`, `websecurePort: 8443` | Traefik pods, the egress path to the Infisical host |
| `networkPolicy.extraEgress` | `[]` | More egress rules (NetworkPolicy egress rule list), for example the PAM resources |
| `networkPolicy.publicEgress.except` | RFC 1918 and link-local ranges | Ranges blocked in the public internet egress |
| `infisical-gateway` | object | Values passed unchanged to upstream |

Only upstream overrides are listed in `charts/values.yaml`. The default image,
5Gi capacity, ReadWriteOnce access mode, enabled persistence, empty existingClaim
and Service already match live. The security contexts add the Pod Security
`restricted` fields: no privilege escalation, drop all capabilities and the
`RuntimeDefault` seccomp profile. Resource overrides preserve
the live 10m CPU request and 256Mi memory limit.

The environment file holds the gateway name, domain, relay name, storage class
and Infisical connection. It enables token enrollment with those settings,
because upstream requires the gateway name and domain when enrollment is on.
The default render leaves enrollment off and is a validation baseline, not the
deployment configuration. No IngressRoute is needed for this gateway.

## Direct listen

In direct-listen mode, Infisical connects to the gateway. No relay is used.

1. Set `infisical-gateway.gateway.listenAddress` to `host:port`, for example
   `gw-1.example.com:8443`. The address goes into the gateway certificate.
   Infisical and the PAM clients must resolve and reach it.
2. Set `loadBalancer.enabled: true` and `loadBalancer.ip` to a free address in
   the MetalLB pool. The DNS name in step 1 must point to this address.
3. Do not set `relayName` unless the gateway must run in both modes.

The chart fails when `loadBalancer.enabled` is true and `listenAddress` or
`loadBalancer.ip` is empty. Upstream also makes a ClusterIP Service on the
same port when `listenAddress` is set.

## Network policy

With the `prod` profile, each release renders one NetworkPolicy named
`<release>` for its gateway pod. All other traffic to and from the pod is denied.

| Direction | Allowed |
| --- | --- |
| Ingress on the listen port | Infisical server pods, `networkPolicy.clientCidrs` |
| Egress | DNS, Traefik (Infisical API), API server, `networkPolicy.extraEgress`, public internet |

The LoadBalancer Service uses `externalTrafficPolicy: Local`. With `Cluster`,
kube-proxy changes the source of every connection through the LoadBalancer
address to a node address, also for pods, so the policy cannot match the
Infisical pods or a client address. With `Local`, MetalLB announces the address
only from the node that runs the gateway pod.

To run more than one gateway in a namespace, use one release for each gateway.
Give each release its own `gateway.name`, enrollment Secret name and Infisical
secret path.

## Upgrades

Use `/opt/homebrew/bin/helm`. Change the dependency version only after checking
upstream changes, then run `helm dependency update charts` with isolated Helm
configuration. Keep the generated `Chart.lock`. Do not edit upstream templates.

Run the local CI checks:

```sh
export TMPDIR=/tmp/ulw-wrappers/infisical-gateway/
mkdir -p "$TMPDIR"
../.omo/wrapper-charts/tools/checks.sh "$PWD" "$TMPDIR"
```

Render with the environment values and compare with the live Application before
adoption or an upgrade. Never change storage class, claim name, capacity,
access modes or `existingClaim` as part of this adoption.

## Adoption notes

The parity target is the live Application, not the uncommitted old
`apps/infisical-gateway/values/prod.yaml`. That file was not changed.
Live discovery on October 30, 2026 showed six tracked resources and
Healthy/Synced status. The five upstream resources must stay SAME:
Deployment, Service, ServiceAccount, ClusterRoleBinding and PVC.

The intended secret migration has two differences:

- NEW `InfisicalStaticSecret/infisical-gateway-enrollment-token`: use the shared
  v1beta1 authentication reference. Preserve the live source path, recursive
  lookup, Opaque type and single `enrollment-token` key mapped from
  `GATEWAY_ENROLLMENT_TOKEN`. Refresh remains 60 seconds. The target policy
  changes from Owner to Orphan so deletion cannot delete the token Secret.
  Standard wrapper labels are added only to the new wrapper-owned object.
- PRUNE `InfisicalSecret/infisical-secret-infisical-gateway-environment`: the old
  controller must stop before the new controller manages the same Secret.

Before the first sync, the operator must orphan-delete the old resource:

```sh
kubectl delete infisicalsecret infisical-secret-infisical-gateway-environment \
  -n infisical-gateway --cascade=orphan
```

This is a future operator step. It was not run during local validation. Do not
delete the target Secret or the PVC. Then sync the new Application manually
and confirm the StaticSecret is ready.

The live Application has no sync options or ignoreDifferences to retain.
The new Application uses project `platform`, GHCR and manual sync, with
`Delete=false` to protect the Application. Upstream 1.2.0 has no `crds/` folder,
and the live Application tracks no CRDs; `skipCrds` is not needed.

The local checks passed with exit code 0: 3 test suites, 16 tests. Kubeconform
validated 5 resources and skipped the StaticSecret in the all-on render; the
default render validated 4 resources. Both had 0 invalid resources and 0 errors.
The development render parity result was:

```text
SUMMARY SAME=5 CHANGED=0 NEW=1 PRUNE=1 HOOK=0 UNKNOWN-KIND=0
```

All five upstream resources, including the PVC, are SAME. The only differences
are the secret migration described above. Written YAML, the dependency lock,
JSON schema and rendered manifests passed yq parsing. Helm templates were
parsed after rendering.

Evidence is in `../.omo/evidence/wrappers/infisical-gateway/`.
