# aws-crossplane-stack

Installs Crossplane core via Helm and publishes the provider/function stack APIs
used to bootstrap a target Crossplane control plane.

## Overview

`CrossplaneStack` is the core layer for a target cluster. It creates:

1. **Crossplane Helm Release** — Crossplane from the stable chart repo.
2. **Optional NodePool Object** — dedicated scheduling for Crossplane core pods.
3. **Usage safeguard** — deletion ordering when the NodePool is enabled.

It does not render target-cluster Provider packages, Function packages,
ProviderConfigs, DeploymentRuntimeConfigs, or PodIdentity. Those concerns stay
separate XRs in this same configuration package:

- `FunctionsStack`
- `AWSProviderStack`
- `GitHubProviderStack`
- `HelmProviderStack`
- `KubernetesProviderStack`
- `ZitadelProviderStack`

Application-specific Listmonk and OpenPanel providers are optional. Install
`ghcr.io/hops-ops/provider-listmonk` or `ghcr.io/hops-ops/provider-openpanel`
separately in the target control plane when needed, with their own runtime and
provider configuration.

## Usage

### Minimal

```yaml
apiVersion: aws.hops.ops.com.ai/v1alpha1
kind: CrossplaneStack
metadata:
  name: crossplane
  namespace: default
spec:
  clusterName: my-cluster
```

### With dedicated Crossplane nodes

```yaml
apiVersion: aws.hops.ops.com.ai/v1alpha1
kind: CrossplaneStack
metadata:
  name: crossplane
  namespace: default
spec:
  clusterName: production
  labels:
    team: platform
  install:
    values:
      resourcesCrossplane:
        requests:
          cpu: 500m
          memory: 1Gi
  nodePool:
    enabled: true
    nodeClassName: hops-default
```

When enabled, the Crossplane NodePool defaults to cheap, flexible Spot capacity:
c/m/r/t instance categories, generation 4 or newer, Linux, and no architecture
pin. Workloads that require x86 images should set
`nodeSelector: {kubernetes.io/arch: amd64}` or equivalent affinity.

### Function packages

Function packages such as `function-auto-ready` are installed by
`FunctionsStack`, not by `CrossplaneStack`.

For the Crossplane community auto-ready, go-templating, and patch-and-transform
packages, omit `spec.functions.<name>.version` to use the stack release’s default.
Each function can still have its own runtime configuration. Specify a version for
a temporary hold or any other function package.

### Next layer

After Crossplane core is healthy, install the provider-specific packages you
need, such as `AWSProviderStack`, `KubernetesProviderStack`, and
`HelmProviderStack`. Those provider XRs can set
`spec.nodePool.enabled: true` to use this stack's Crossplane NodePool, whose
default name remains `hops-crossplane`. Provider runtimes inherit the
CrossplaneStack NodePool placement rather than creating their own pools.

Set `spec.providers.<suffix>.runtimeConfig.args` to pass command-line flags to a
single AWS provider runtime. For example, set `spec.providers.ec2.runtimeConfig.args`
to `["--skip-default-tags"]` to have the EC2 resources manage their tag maps
explicitly.

## Crossplane Helm release status

`CrossplaneStack` reports the release's readiness, namespace, name, and chart
version under `status.helmRelease`. Update clients that read the former
`status.crossplane` fields to use the new path. Crossplane 2.5 reserves
`status.crossplane` for controller state.

## Development

```bash
make render          # Render all examples
make validate        # Validate rendered output
make test            # Run KCL unit tests
make render:minimal  # Render single example
```

## Import an existing pod identity

Use `spec.aws.podIdentity` to set the existing PodIdentity composite name, IAM role name and EKS association ID. Start with identity management policies set to Observe. Supply the complete inline policies and managed policy ARNs that the role should have when you enable Update. An explicit empty list replaces that policy set. Omitting either list retains the stack's defaults. Set `spec.manageProviderConfig: false` when the existing ProviderConfigs have a separate owner.

Match the cluster, namespace and service account to the existing association. Transfer the existing writer before enabling updates and verify the same role and association IDs after reconciliation. The stack keeps managing its PodIdentity and its deletion dependency. [Import example](examples/awsproviderstacks/import-identity.yaml)
