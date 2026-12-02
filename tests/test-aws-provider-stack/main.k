import models.io.upbound.dev.meta.v1alpha1 as metav1alpha1

_composition = "apis/awsproviderstacks/composition.yaml"
_xrd = "apis/awsproviderstacks/definition.yaml"

_items = [
    metav1alpha1.CompositionTest {
        metadata.name = "minimal-renders-provider"
        spec = {
            compositionPath = _composition
            xrdPath = _xrd
            timeoutSeconds = 60
            validate = False
            xr = {
                apiVersion = "crossplane.hops.ops.com.ai/v1alpha1"
                kind = "AWSProviderStack"
                metadata.name = "aws"
                spec = {
                    clusterName = "my-cluster"
                    kubernetesProviderConfigRef.name = "my-cluster"
                    aws.region = "us-east-1"
                    providers = {iam = {}, s3 = {}}
                }
            }
            assertResources = [
                {
                    apiVersion = "kubernetes.m.crossplane.io/v1alpha1"
                    kind = "Object"
                    metadata.name = "sa-aws"
                    spec.forProvider.manifest = {
                        kind = "ServiceAccount"
                        metadata = {name = "my-cluster-crossplane-aws", namespace = "crossplane-system"}
                    }
                }
                {
                    apiVersion = "kubernetes.m.crossplane.io/v1alpha1"
                    kind = "Object"
                    metadata.name = "drc-aws"
                    spec.forProvider.manifest.spec.deploymentTemplate.spec.template.spec.serviceAccountName = "my-cluster-crossplane-aws"
                }
                {
                    apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                    kind = "PodIdentity"
                    metadata.name = "pod-identity"
                    spec = {
                        clusterName = "my-cluster"
                        region = "us-east-1"
                        serviceAccount = {name = "my-cluster-crossplane-aws", namespace = "crossplane-system"}
                    }
                }
                {
                    apiVersion = "kubernetes.m.crossplane.io/v1alpha1"
                    kind = "Object"
                    metadata.name = "provider-family-aws"
                    spec.forProvider.manifest.spec = {
                        package = "xpkg.crossplane.io/crossplane-contrib/provider-family-aws:v2.10.0"
                        skipDependencyResolution = True
                        runtimeConfigRef.name = "my-cluster-aws"
                    }
                }
                {
                    apiVersion = "kubernetes.m.crossplane.io/v1alpha1"
                    kind = "Object"
                    metadata.name = "provider-aws-iam"
                    spec.forProvider.manifest.spec.package = "xpkg.crossplane.io/crossplane-contrib/provider-aws-iam:v2.10.0"
                }
                {
                    apiVersion = "kubernetes.m.crossplane.io/v1alpha1"
                    kind = "Object"
                    metadata.name = "provider-aws-s3"
                    spec.forProvider.manifest.spec.package = "xpkg.crossplane.io/crossplane-contrib/provider-aws-s3:v2.10.0"
                }
            ]
        }
    }

    metav1alpha1.CompositionTest {
        metadata.name = "nodepool-schedules-runtime"
        spec = {
            compositionPath = _composition
            xrdPath = _xrd
            timeoutSeconds = 60
            validate = False
            xr = {
                apiVersion = "crossplane.hops.ops.com.ai/v1alpha1"
                kind = "AWSProviderStack"
                metadata.name = "aws"
                spec = {
                    clusterName = "my-cluster"
                    kubernetesProviderConfigRef.name = "my-cluster"
                    aws.region = "us-east-1"
                    nodePool.enabled = True
                    providers = {iam = {}}
                }
            }
            assertResources = [
                {
                    apiVersion = "kubernetes.m.crossplane.io/v1alpha1"
                    kind = "Object"
                    metadata.name = "drc-aws"
                    spec.forProvider.manifest.spec.deploymentTemplate.spec.template.spec = {
                        nodeSelector = {"workload-type" = "crossplane"}
                        tolerations = [
                            {key = "crossplane", operator = "Equal", value = "true", effect = "NoSchedule"}
                        ]
                    }
                }
            ]
        }
    }
    metav1alpha1.CompositionTest {
        metadata.name = "externally-managed-identity"
        spec = {
            compositionPath = "apis/awsproviderstacks/composition.yaml"
            xrdPath = "apis/awsproviderstacks/definition.yaml"
            xrPath = "examples/awsproviderstacks/external-identity.yaml"
            timeoutSeconds = 60
            validate = False
            observedResources = [{
                apiVersion = "kubernetes.m.crossplane.io/v1alpha1"
                kind = "Object"
                metadata.name = "provider-family-aws"
                metadata.namespace = "default"
                metadata.annotations = {"crossplane.io/composition-resource-name" = "provider-family-aws"}
                status.conditions = [{type = "Ready", status = "True"}]
            }]
            assertResources = [
                {
                    apiVersion = "kubernetes.m.crossplane.io/v1alpha1"
                    kind = "Object"
                    metadata.name = "provider-family-aws"
                }
                {
                    apiVersion = "crossplane.hops.ops.com.ai/v1alpha1"
                    kind = "AWSProviderStack"
                    metadata.name = "existing"
                    status.ready = True
                }
            ]
        }
    }
]

items = _items
