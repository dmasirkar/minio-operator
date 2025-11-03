# MinIO Operator - Project Summary

## Overview

This project is a Kubernetes Operator for deploying and managing MinIO S3 storage on OpenShift 4.x clusters. Built using the Operator SDK with Helm charts, it provides a declarative way to deploy MinIO instances through Custom Resources.

## Project Structure

```
minio-operator/
├── config/                          # Operator configuration files
│   ├── crd/                         # Custom Resource Definitions
│   │   └── bases/
│   │       └── storage.example.com_minios.yaml
│   ├── default/                     # Default kustomization
│   ├── manager/                     # Operator manager deployment
│   ├── rbac/                        # RBAC resources
│   ├── samples/                     # Sample Custom Resources
│   │   └── storage_v1alpha1_minio.yaml
│   └── scorecard/                   # Scorecard configuration
│
├── helm-charts/                     # Helm chart for MinIO
│   └── minio/
│       ├── Chart.yaml               # Chart metadata
│       ├── values.yaml              # Default values
│       └── templates/               # Kubernetes manifests templates
│           ├── deployment.yaml      # MinIO deployment
│           ├── service.yaml         # MinIO service
│           ├── pvc.yaml             # Persistent volume claim
│           ├── secret.yaml          # Credentials secret
│           ├── route-api.yaml       # API route
│           ├── route-console.yaml   # Console UI route
│           ├── NOTES.txt            # Post-install notes
│           └── _helpers.tpl         # Helm helpers
│
├── examples/                        # Example configurations
│   ├── minimal-minio.yaml           # Minimal deployment
│   ├── development-minio.yaml       # Development setup
│   ├── production-minio.yaml        # Production setup
│   ├── large-storage-minio.yaml     # Large storage setup
│   └── README.md                    # Examples documentation
│
├── manifests-backup/                # Original manual deployment manifests
│
├── Dockerfile                       # Operator container image
├── Makefile                         # Build and deployment tasks
├── PROJECT                          # Operator SDK project config
├── watches.yaml                     # Helm chart watch configuration
├── deploy.sh                        # Automated deployment script
├── README.md                        # Main documentation
├── QUICKSTART.md                    # Quick start guide
├── CHANGELOG.md                     # Version history
├── LICENSE                          # Apache 2.0 license
└── .gitignore                       # Git ignore rules
```

## Key Components

### 1. Custom Resource Definition (CRD)

**File**: `config/crd/bases/storage.example.com_minios.yaml`

Defines the `Minio` custom resource with the following specification:
- API Group: `storage.example.com`
- Version: `v1alpha1`
- Kind: `Minio`
- Scope: Namespaced

### 2. Helm Chart

**Location**: `helm-charts/minio/`

The Helm chart manages the following Kubernetes resources:
- **PersistentVolumeClaim**: Data storage for MinIO
- **Secret**: MinIO root credentials
- **Deployment**: MinIO server pods
- **Service**: ClusterIP service for API and Console
- **Routes**: OpenShift routes for external access

### 3. Operator Manager

**File**: `config/manager/manager.yaml`

Deploys the Helm-based operator that watches for `Minio` custom resources and reconciles them using the Helm chart.

### 4. RBAC Configuration

**Location**: `config/rbac/`

Includes:
- Service account for the operator
- Roles and role bindings for managing MinIO resources
- Cluster roles for CRD access

## Configuration Options

### MinIO Deployment Configuration

| Parameter | Description | Default |
|-----------|-------------|---------|
| `credentials.rootUser` | MinIO root username | `minio` |
| `credentials.rootPassword` | MinIO root password | `minio123` |
| `persistence.size` | Storage size | `20Gi` |
| `persistence.storageClassName` | Storage class | `""` (default) |
| `resources.limits.cpu` | CPU limit | `250m` |
| `resources.limits.memory` | Memory limit | `1Gi` |
| `service.apiPort` | S3 API port | `9000` |
| `service.consolePort` | Console UI port | `9090` |
| `routeApi.enabled` | Enable API route | `true` |
| `routeConsole.enabled` | Enable Console route | `true` |

See `helm-charts/minio/values.yaml` for all available options.

## Deployment Methods

### Method 1: Automated Deployment Script

```bash
./deploy.sh [namespace]
```

### Method 2: Manual Step-by-Step

```bash
# 1. Create namespace
oc new-project minio

# 2. Install CRD
oc apply -f config/crd/bases/storage.example.com_minios.yaml

# 3. Deploy operator
make deploy IMG=<registry>/minio-operator:latest

# 4. Create MinIO instance
oc apply -f config/samples/storage_v1alpha1_minio.yaml
```

### Method 3: Using Examples

```bash
oc apply -f examples/production-minio.yaml
```

## Managed Resources

When you create a `Minio` custom resource, the operator automatically creates and manages:

1. **PVC** (`<name>-pvc`): Persistent storage for MinIO data
2. **Secret** (`<name>-secret`): MinIO credentials
3. **Deployment** (`<name>`): MinIO server
4. **Service** (`<name>-service`): Internal service
5. **Route** (`<name>-api`): External API access
6. **Route** (`<name>-console`): External Console UI access

## Customization Examples

### Minimal Deployment
```yaml
spec:
  persistence:
    size: 10Gi
```

### Production Deployment
```yaml
spec:
  credentials:
    rootUser: "admin"
    rootPassword: "SecurePassword123!"
  persistence:
    size: 500Gi
    storageClassName: "fast-ssd"
  resources:
    limits:
      cpu: 2000m
      memory: 8Gi
```

### Development Deployment
```yaml
spec:
  persistence:
    size: 5Gi
  resources:
    limits:
      cpu: 200m
      memory: 512Mi
  routeApi:
    tls:
      enabled: false
```

## Operator Lifecycle

### Installation
1. CRD is installed in the cluster
2. Operator deployment is created
3. Operator watches for `Minio` custom resources

### Reconciliation Loop
1. User creates/updates `Minio` CR
2. Operator detects the change
3. Helm chart is rendered with CR values
4. Kubernetes resources are created/updated
5. Operator monitors resource status

### Deletion
1. User deletes `Minio` CR
2. Operator removes all managed resources
3. PVC deletion follows Kubernetes retention policy

## Development

### Prerequisites
- Operator SDK v1.33.0+
- Docker or Podman
- Access to OpenShift cluster
- kubectl/oc CLI

### Build Operator

```bash
# Build image
make docker-build IMG=quay.io/<username>/minio-operator:v0.1.0

# Push image
make docker-push IMG=quay.io/<username>/minio-operator:v0.1.0

# Deploy to cluster
make deploy IMG=quay.io/<username>/minio-operator:v0.1.0
```

### Testing

```bash
# Install CRD
make install

# Run locally (without building image)
make run

# Run in another terminal
oc apply -f config/samples/storage_v1alpha1_minio.yaml
```

### Cleanup

```bash
# Undeploy operator
make undeploy

# Uninstall CRD
make uninstall
```

## Makefile Targets

| Target | Description |
|--------|-------------|
| `help` | Show available targets |
| `docker-build` | Build operator image |
| `docker-push` | Push operator image |
| `deploy` | Deploy operator to cluster |
| `undeploy` | Remove operator from cluster |
| `install` | Install CRDs |
| `uninstall` | Remove CRDs |
| `run` | Run operator locally |
| `bundle` | Generate OLM bundle |

## Version Information

- **Operator Version**: 0.1.0
- **Operator SDK**: v1.33.0
- **Helm Operator**: v1.33.0
- **API Version**: storage.example.com/v1alpha1
- **MinIO Image**: quay.io/minio/minio:latest

## Technical Architecture

### Operator Type
Helm-based operator using Operator SDK

### Reconciliation
The operator uses Helm to render and apply Kubernetes manifests based on the `Minio` CR specification.

### Watch Configuration
Defined in `watches.yaml`:
```yaml
- group: storage.example.com
  version: v1alpha1
  kind: Minio
  chart: helm-charts/minio
```

### Controller Logic
The Helm operator automatically:
- Installs/upgrades the Helm release when CR is created/updated
- Uninstalls the Helm release when CR is deleted
- Reconciles on any changes to managed resources

## Security Considerations

1. **Credentials**: Stored in Kubernetes Secrets
2. **TLS**: Routes configured with edge termination
3. **RBAC**: Minimal required permissions
4. **Image**: Official MinIO image from quay.io
5. **Network**: ClusterIP service, Routes for external access

## Monitoring and Observability

### Check Operator Status
```bash
oc get deployment -n minio-operator-system
oc logs -n minio-operator-system deployment/minio-operator-controller-manager
```

### Check MinIO Status
```bash
oc get minios -n minio
oc describe minio <name> -n minio
oc get all,pvc,route -n minio
```

### Access URLs
```bash
# Console
oc get route -n minio <name>-console -o jsonpath='{.spec.host}'

# API
oc get route -n minio <name>-api -o jsonpath='{.spec.host}'
```

## Known Limitations

1. **Single Instance**: Only single-node MinIO deployment (not distributed)
2. **Storage**: Requires ReadWriteOnce PVC
3. **Upgrades**: Manual MinIO version management
4. **Backup**: No automated backup/restore

## Future Enhancements

- [ ] Distributed MinIO support (multiple nodes)
- [ ] Automatic backup and restore
- [ ] MinIO version upgrade automation
- [ ] Prometheus metrics integration
- [ ] Custom TLS certificate support
- [ ] Multi-tenant isolation
- [ ] Quota management
- [ ] Lifecycle policies

## Documentation

- **README.md**: Comprehensive operator documentation
- **QUICKSTART.md**: Fast deployment guide
- **examples/README.md**: Example configurations guide
- **CHANGELOG.md**: Version history and release notes

## Support and Contribution

### Getting Help
- Review the documentation in `README.md`
- Check `QUICKSTART.md` for common tasks
- Review examples in `examples/` directory
- Check troubleshooting section in README

### Contributing
- Fork the repository
- Create a feature branch
- Make your changes
- Submit a pull request

## References

- [MinIO Official Documentation](https://min.io/docs/)
- [Operator SDK Documentation](https://sdk.operatorframework.io/)
- [Helm Operator Guide](https://sdk.operatorframework.io/docs/building-operators/helm/)
- [OpenShift Documentation](https://docs.openshift.com/)
- [Kubernetes Operators](https://kubernetes.io/docs/concepts/extend-kubernetes/operator/)

## License

Apache License 2.0 - See LICENSE file for details

## Author

dmasirkar

## Changelog

See CHANGELOG.md for detailed version history.

