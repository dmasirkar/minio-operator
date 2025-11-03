# MinIO Operator - Example Configurations

This directory contains example MinIO Custom Resource (CR) configurations for different use cases.

## Available Examples

### 1. Minimal MinIO (`minimal-minio.yaml`)

A minimal MinIO deployment with default settings. Perfect for getting started quickly.

**Use Case**: Quick testing, development environments

**Features**:
- 10Gi storage
- Default credentials
- Minimal configuration

**Deploy**:
```bash
oc apply -f examples/minimal-minio.yaml
```

### 2. Development MinIO (`development-minio.yaml`)

A development-focused MinIO deployment with minimal resources and no TLS.

**Use Case**: Local development, testing

**Features**:
- 5Gi storage
- Low resource requirements (50m CPU, 128Mi memory)
- No TLS (faster development)
- Latest MinIO image

**Deploy**:
```bash
oc new-project minio-dev
oc apply -f examples/development-minio.yaml
```

### 3. Production MinIO (`production-minio.yaml`)

A production-ready MinIO deployment with higher resources and security.

**Use Case**: Production workloads, enterprise deployments

**Features**:
- 500Gi storage
- High resource allocation (2 CPU cores, 8Gi memory)
- Pinned MinIO version for stability
- Custom hostnames for routes
- TLS enabled
- Specific storage class
- Node selectors for production nodes

**Deploy**:
```bash
# Edit the file first to customize:
# - Update credentials
# - Set your storage class
# - Configure custom hostnames
# - Adjust resource limits as needed

oc new-project minio-production
oc apply -f examples/production-minio.yaml
```

### 4. Large Storage MinIO (`large-storage-minio.yaml`)

MinIO deployment optimized for large data storage requirements.

**Use Case**: Data lakes, backups, media storage

**Features**:
- 1Ti (1 Terabyte) storage
- Moderate resource allocation
- TLS enabled
- Optimized for storage capacity

**Deploy**:
```bash
# Ensure your cluster has sufficient storage capacity
oc apply -f examples/large-storage-minio.yaml
```

## Customization Guide

All examples can be customized by editing the YAML before applying. Common customizations:

### Change Credentials

```yaml
spec:
  credentials:
    rootUser: "your-username"
    rootPassword: "your-secure-password"
```

**Important**: 
- Username must be at least 3 characters
- Password must be at least 8 characters

### Adjust Storage Size

```yaml
spec:
  persistence:
    size: 100Gi  # Change to your desired size
```

### Specify Storage Class

```yaml
spec:
  persistence:
    storageClassName: "your-storage-class-name"
```

To see available storage classes:
```bash
oc get storageclass
```

### Modify Resource Limits

```yaml
spec:
  resources:
    limits:
      cpu: 1000m     # 1 CPU core
      memory: 2Gi
    requests:
      cpu: 500m      # 0.5 CPU core
      memory: 1Gi
```

### Custom Hostnames for Routes

```yaml
spec:
  routeApi:
    host: "minio-api.apps.your-domain.com"
  routeConsole:
    host: "minio-ui.apps.your-domain.com"
```

### Disable Routes (Use Port Forwarding Instead)

```yaml
spec:
  routeApi:
    enabled: false
  routeConsole:
    enabled: false
```

Then access via port-forward:
```bash
oc port-forward svc/minio-sample-service 9000:9000 9090:9090
```

### Node Placement

```yaml
spec:
  nodeSelector:
    node-role.kubernetes.io/worker: ""
    disk-type: ssd  # Custom labels
  
  tolerations:
    - key: "dedicated"
      operator: "Equal"
      value: "storage"
      effect: "NoSchedule"
```

## Deployment Workflow

1. **Choose an Example**: Select the example that best matches your use case
2. **Customize** (if needed): Edit the YAML to match your requirements
3. **Create Namespace** (if different):
   ```bash
   oc new-project your-namespace
   ```
4. **Deploy**:
   ```bash
   oc apply -f examples/your-chosen-example.yaml
   ```
5. **Verify Deployment**:
   ```bash
   oc get pods -n your-namespace
   oc get minios -n your-namespace
   ```
6. **Access MinIO**:
   ```bash
   # Get Console URL
   oc get route -n your-namespace | grep console
   
   # Get API URL
   oc get route -n your-namespace | grep api
   ```

## Multiple MinIO Instances

You can run multiple MinIO instances in different namespaces:

```bash
# Deploy development instance
oc new-project minio-dev
oc apply -f examples/development-minio.yaml

# Deploy production instance
oc new-project minio-prod
oc apply -f examples/production-minio.yaml
```

Or in the same namespace with different names:

```yaml
# Edit the metadata.name field in each file
metadata:
  name: minio-app1
  namespace: minio
```

## Troubleshooting

### Check Deployment Status

```bash
oc get minios -n minio
oc describe minio <minio-name> -n minio
```

### View All Resources

```bash
oc get all,pvc,route,secret -n minio
```

### Check Logs

```bash
# MinIO pods
oc logs -n minio -l app.kubernetes.io/name=minio

# Operator logs (if you deployed the operator)
oc logs -n minio-operator-system deployment/minio-operator-controller-manager
```

### PVC Not Binding

If the PVC is stuck in "Pending":
1. Check available storage classes: `oc get sc`
2. Verify you have sufficient quota
3. Set a specific storage class in the CR

### Routes Not Working

1. Verify routes are created: `oc get routes -n minio`
2. Check route details: `oc describe route <route-name> -n minio`
3. Ensure OpenShift router is running

## Best Practices

1. **Use Specific Image Tags in Production**: Don't use `latest` tag
2. **Secure Credentials**: Use strong passwords, consider using Secrets
3. **Right-size Resources**: Monitor and adjust based on actual usage
4. **Use Appropriate Storage Class**: Choose SSD for performance, or standard for cost
5. **Enable TLS in Production**: Always use TLS-enabled routes
6. **Regular Backups**: Backup your MinIO data regularly
7. **Version Control**: Keep your CR definitions in Git

## Next Steps

- Review the main [README.md](../README.md) for more information
- Check the [QUICKSTART.md](../QUICKSTART.md) for quick deployment guide
- Visit [MinIO Documentation](https://min.io/docs/) for MinIO features

