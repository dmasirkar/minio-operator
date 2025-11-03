# MinIO Operator - Quick Start Guide

This guide will help you quickly deploy the MinIO Operator and create a MinIO instance on OpenShift.

## Prerequisites

- OpenShift 4.x cluster with CLI access
- Admin or sufficient permissions to install operators

## 5-Minute Deployment

### Step 1: Create Project

```bash
oc new-project minio
```

### Step 2: Install the CRD

```bash
oc apply -f config/crd/bases/storage.example.com_minios.yaml
```

### Step 3: Deploy the Operator

**Option A: Using manifests directly**

```bash
# Deploy RBAC, service account, and operator
oc apply -k config/rbac
oc apply -f config/manager/manager.yaml
```

**Option B: Build and deploy (if you have Docker/Podman)**

```bash
# Build the operator image
make docker-build IMG=quay.io/<your-username>/minio-operator:v0.0.1

# Push to registry
make docker-push IMG=quay.io/<your-username>/minio-operator:v0.0.1

# Deploy
make deploy IMG=quay.io/<your-username>/minio-operator:v0.0.1
```

### Step 4: Create MinIO Instance

Apply the sample MinIO Custom Resource:

```bash
oc apply -f config/samples/storage_v1alpha1_minio.yaml
```

### Step 5: Wait for Deployment

```bash
# Watch the deployment
oc get pods -n minio -w

# Wait for the pod to be ready
oc wait --for=condition=ready pod -l app.kubernetes.io/name=minio -n minio --timeout=300s
```

### Step 6: Get Access Information

```bash
# Get the Console URL (Web UI)
echo "Console URL: https://$(oc get route -n minio minio-sample-console -o jsonpath='{.spec.host}')"

# Get the API URL (S3 endpoint)
echo "API URL: https://$(oc get route -n minio minio-sample-api -o jsonpath='{.spec.host}')"

# Get credentials (default)
echo "Username: minio"
echo "Password: minio123"
```

### Step 7: Access MinIO

1. **Web Console**: Open the Console URL in your browser and login with the credentials
2. **S3 API**: Use the API URL as your S3 endpoint in your application or CLI tools

## Example: Using MinIO Client (mc)

```bash
# Install mc if not already installed
# https://min.io/docs/minio/linux/reference/minio-mc.html

# Configure mc with your MinIO instance
mc alias set myminio https://$(oc get route -n minio minio-sample-api -o jsonpath='{.spec.host}') minio minio123

# Create a bucket
mc mb myminio/test-bucket

# List buckets
mc ls myminio

# Upload a file
echo "Hello MinIO" > test.txt
mc cp test.txt myminio/test-bucket/

# List objects in bucket
mc ls myminio/test-bucket/
```

## Customization

To customize your MinIO deployment, edit the Custom Resource before applying:

```yaml
apiVersion: storage.example.com/v1alpha1
kind: Minio
metadata:
  name: my-custom-minio
  namespace: minio
spec:
  # Change credentials
  credentials:
    rootUser: "admin"
    rootPassword: "MySecurePassword123"
  
  # Increase storage
  persistence:
    size: 100Gi
  
  # Increase resources
  resources:
    limits:
      cpu: 1000m
      memory: 4Gi
    requests:
      cpu: 100m
      memory: 512Mi
```

## Troubleshooting

### Check operator logs

```bash
oc logs -n minio-operator-system deployment/minio-operator-controller-manager -f
```

### Check MinIO pod logs

```bash
oc logs -n minio -l app.kubernetes.io/name=minio
```

### Verify all resources

```bash
oc get all,pvc,route,secret -n minio
```

### Common Issues

**Issue**: PVC not binding
```bash
# Check storage classes
oc get storageclass

# If you have a specific storage class, update the CR:
spec:
  persistence:
    storageClassName: "your-storage-class"
```

**Issue**: Routes not accessible
```bash
# Check route status
oc get routes -n minio
oc describe route minio-sample-api -n minio
```

**Issue**: Pod not starting
```bash
# Check pod events
oc describe pod -n minio -l app.kubernetes.io/name=minio

# Check for image pull issues
oc get events -n minio --sort-by='.lastTimestamp'
```

## Cleanup

To remove everything:

```bash
# Delete MinIO instance
oc delete -f config/samples/storage_v1alpha1_minio.yaml

# Delete operator
oc delete -k config/default

# Delete CRD
oc delete crd minios.storage.example.com

# Delete project
oc delete project minio
```

## Next Steps

- Read the full [README.md](README.md) for detailed configuration options
- Explore MinIO features at [https://min.io/docs/](https://min.io/docs/)
- Integrate with your applications using S3-compatible SDKs

