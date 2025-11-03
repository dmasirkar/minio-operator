# MinIO Operator for OpenShift

This repository contains a Kubernetes Operator for deploying and managing MinIO S3 storage on OpenShift 4.x clusters. The operator is built using the [Operator SDK](https://sdk.operatorframework.io/) with Helm charts.

## ⚡ Quick Start - Choose Your Method

**🚀 Want to deploy MinIO right now?** Use the simple deployment:
```bash
./deploy-simple.sh
```

**📖 Need detailed instructions?** See [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md)

### Two Deployment Options:

1. **Direct Deployment** (Recommended - Works immediately)
   - No image building required
   - Deploy in < 1 minute
   - Perfect for development and production
   - ✅ **Use this if you want MinIO running quickly!**

2. **Operator-Based Deployment** (Advanced)
   - Requires building container image
   - Declarative management through Custom Resources
   - Good for managing multiple MinIO instances
   - ⚠️ **Requires Docker/Podman and container registry access**

## Overview

MinIO is a high-performance, S3-compatible object storage system. This operator simplifies the deployment and management of MinIO instances on OpenShift by providing:

- **Automated Deployment**: Deploy MinIO with a single Custom Resource
- **Persistent Storage**: Automatic PVC provisioning for data persistence
- **OpenShift Routes**: Pre-configured routes for both API and Console access
- **Security**: TLS-enabled routes with configurable credentials
- **Resource Management**: Configurable CPU and memory limits

## Architecture

The operator manages the following Kubernetes resources:
- **PersistentVolumeClaim**: For MinIO data storage
- **Secret**: For MinIO credentials (root user and password)
- **Deployment**: MinIO server pods
- **Service**: ClusterIP service exposing API (9000) and Console (9090) ports
- **Routes**: OpenShift routes for external access to API and Console

## Prerequisites

- OpenShift 4.x cluster
- `oc` CLI tool installed and configured
- Cluster admin or sufficient permissions to create CRDs, operators, and RBAC resources
- Operator SDK v1.33.0 or later (for development)

## Quick Start

### 1. Clone the Repository

```bash
git clone https://github.com/dmasirkar/minio-operator
cd minio-operator
```

### 2. Deploy the Operator

#### Option A: Deploy using Kustomize (Recommended)

```bash
# Create the minio namespace
oc new-project minio

# Install the CRD
oc apply -f config/crd/bases/storage.example.com_minios.yaml

# Build and deploy the operator
make deploy IMG=<your-registry>/minio-operator:latest
```

#### Option B: Deploy without building (using manifests)

```bash
# Create the minio namespace
oc new-project minio

# Install the CRD
oc apply -f config/crd/bases/storage.example.com_minios.yaml

# Deploy the operator resources
oc apply -k config/default
```

### 3. Create a MinIO Instance

Create a MinIO instance by applying the sample Custom Resource:

```bash
oc apply -f config/samples/storage_v1alpha1_minio.yaml
```

Or create a custom MinIO instance:

```yaml
apiVersion: storage.example.com/v1alpha1
kind: Minio
metadata:
  name: my-minio
  namespace: minio
spec:
  credentials:
    rootUser: "admin"
    rootPassword: "secretpassword123"
  persistence:
    size: 50Gi
  resources:
    limits:
      cpu: 500m
      memory: 2Gi
    requests:
      cpu: 100m
      memory: 256Mi
```

### 4. Access MinIO

#### Get the Route URLs

```bash
# Get the API route
oc get route -n minio minio-sample-api -o jsonpath='{.spec.host}'

# Get the Console route
oc get route -n minio minio-sample-console -o jsonpath='{.spec.host}'
```

#### Access the Console UI

1. Open the Console route URL in your browser
2. Login with the credentials specified in the Custom Resource (default: `minio`/`minio123`)

#### Use the S3 API

Configure your S3 client (e.g., `aws cli`, `mc`, or application) with:
- **Endpoint**: The API route URL (with https://)
- **Access Key**: The root user from your Custom Resource
- **Secret Key**: The root password from your Custom Resource

Example with MinIO Client (`mc`):

```bash
mc alias set myminio https://$(oc get route -n minio minio-sample-api -o jsonpath='{.spec.host}') minio minio123
mc ls myminio
```

## Configuration Options

### MinIO Credentials

```yaml
credentials:
  rootUser: "minio"        # Must be at least 3 characters
  rootPassword: "minio123" # Must be at least 8 characters
```

### Persistent Storage

```yaml
persistence:
  enabled: true
  storageClassName: ""     # Leave empty for default storage class
  accessMode: ReadWriteOnce
  size: 20Gi
  subPath: minio          # Subdirectory within the volume
```

### Resource Limits

```yaml
resources:
  limits:
    cpu: 250m
    memory: 1Gi
  requests:
    cpu: 20m
    memory: 100Mi
```

### Routes Configuration

```yaml
routeApi:
  enabled: true
  host: ""                # Auto-generated if empty
  tls:
    enabled: true
    termination: edge
    insecureEdgeTerminationPolicy: Redirect

routeConsole:
  enabled: true
  host: ""                # Auto-generated if empty
  tls:
    enabled: true
    termination: edge
    insecureEdgeTerminationPolicy: Redirect
```

### Health Probes

```yaml
livenessProbe:
  enabled: true
  initialDelaySeconds: 30
  periodSeconds: 5
  timeoutSeconds: 1
  successThreshold: 1
  failureThreshold: 3

readinessProbe:
  enabled: true
  initialDelaySeconds: 5
  periodSeconds: 5
  timeoutSeconds: 1
  successThreshold: 1
  failureThreshold: 3
```

## Development

### Prerequisites

- Go 1.21+
- Docker or Podman
- Operator SDK v1.33.0+
- Access to an OpenShift cluster

### Building the Operator

```bash
# Build the operator image
make docker-build IMG=<your-registry>/minio-operator:latest

# Push the operator image
make docker-push IMG=<your-registry>/minio-operator:latest

# Deploy to cluster
make deploy IMG=<your-registry>/minio-operator:latest
```

### Running Locally

```bash
# Install CRDs
make install

# Run the operator locally
make run
```

### Testing

```bash
# Run tests
make test

# Run bundle validation
operator-sdk bundle validate ./bundle
```

## Troubleshooting

### Check Operator Logs

```bash
oc logs -n minio-operator-system deployment/minio-operator-controller-manager -f
```

### Check MinIO Pod Status

```bash
oc get pods -n minio
oc describe pod -n minio <pod-name>
oc logs -n minio <pod-name>
```

### Verify Resources

```bash
# Check if CRD is installed
oc get crd minios.storage.example.com

# Check MinIO instances
oc get minios -n minio

# Check all resources created by the operator
oc get all -n minio
```

### Common Issues

1. **PVC not binding**: Check if a default storage class is configured or specify a storageClassName
2. **Routes not accessible**: Verify OpenShift router is functioning and routes are created
3. **Authentication failures**: Ensure credentials meet minimum requirements (user ≥ 3 chars, password ≥ 8 chars)

## Uninstalling

### Remove a MinIO Instance

```bash
oc delete -f config/samples/storage_v1alpha1_minio.yaml
```

### Uninstall the Operator

```bash
make undeploy
```

### Remove CRDs

```bash
oc delete crd minios.storage.example.com
```

## Migration from Manual Deployment

If you previously deployed MinIO manually using the YAML files in `manifests-backup/`, you can migrate to the operator:

1. **Backup your data** (important!)
2. Delete the manual deployment:
   ```bash
   oc delete -f manifests-backup/
   ```
3. Deploy the operator and create a MinIO instance using the steps above
4. If you need to preserve existing PVCs, update the MinIO Custom Resource to reference them

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

Apache 2.0

## References

- [MinIO Documentation](https://min.io/docs/)
- [Operator SDK Documentation](https://sdk.operatorframework.io/)
- [OpenShift Documentation](https://docs.openshift.com/)

## Support

For issues and questions:
- Open an issue in this repository
- Consult the MinIO documentation
- Check OpenShift operator best practices
