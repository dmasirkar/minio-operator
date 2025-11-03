# MinIO Deployment Guide - Two Working Methods

## ⚠️ Important: Choose Your Deployment Method

There are **two ways** to deploy MinIO on OpenShift:

### Method 1: Direct Deployment (Recommended - Works Immediately) ✅

Deploy MinIO directly without needing the operator. **This works out of the box!**

### Method 2: Operator-Based Deployment (Requires Building Operator Image)

Use the Kubernetes Operator pattern. **Requires additional setup.**

---

## Method 1: Direct Deployment (Quick & Easy) ✅

This method deploys MinIO directly using the Helm chart or Kubernetes manifests.

### Using the Simple Deployment Script

```bash
./deploy-simple.sh
```

That's it! MinIO will be deployed and ready to use.

###Using Manual Commands

```bash
# Create project
oc new-project minio

# Deploy MinIO
oc create -f <(cat <<EOF
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: minio-pvc
  namespace: minio
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 20Gi
  volumeMode: Filesystem
---
apiVersion: v1
kind: Secret
metadata:
  name: minio-secret
  namespace: minio
type: Opaque
stringData:
  minio_root_user: "minio"
  minio_root_password: "minio123"
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: minio
  namespace: minio
spec:
  replicas: 1
  strategy:
    type: Recreate
  selector:
    matchLabels:
      app: minio
  template:
    metadata:
      labels:
        app: minio
    spec:
      containers:
      - name: minio
        image: quay.io/minio/minio:latest
        args:
          - server
          - /data
          - --console-address
          - :9090
        env:
          - name: MINIO_ROOT_USER
            valueFrom:
              secretKeyRef:
                name: minio-secret
                key: minio_root_user
          - name: MINIO_ROOT_PASSWORD
            valueFrom:
              secretKeyRef:
                name: minio-secret
                key: minio_root_password
        ports:
          - containerPort: 9000
            protocol: TCP
            name: api
          - containerPort: 9090
            protocol: TCP
            name: console
        volumeMounts:
          - name: data
            mountPath: /data
            subPath: minio
        resources:
          limits:
            cpu: 250m
            memory: 1Gi
          requests:
            cpu: 20m
            memory: 100Mi
      volumes:
        - name: data
          persistentVolumeClaim:
            claimName: minio-pvc
---
apiVersion: v1
kind: Service
metadata:
  name: minio-service
  namespace: minio
spec:
  type: ClusterIP
  ports:
    - port: 9000
      targetPort: api
      name: api
    - port: 9090
      targetPort: console
      name: console
  selector:
    app: minio
---
apiVersion: route.openshift.io/v1
kind: Route
metadata:
  name: minio-api
  namespace: minio
spec:
  to:
    kind: Service
    name: minio-service
  port:
    targetPort: api
  tls:
    termination: edge
    insecureEdgeTerminationPolicy: Redirect
---
apiVersion: route.openshift.io/v1
kind: Route
metadata:
  name: minio-console
  namespace: minio
spec:
  to:
    kind: Service
    name: minio-service
  port:
    targetPort: console
  tls:
    termination: edge
    insecureEdgeTerminationPolicy: Redirect
EOF
)
```

### Verify Deployment

```bash
# Check all resources
oc get all,pvc,route -n minio

# Get access URLs
echo "Console: https://$(oc get route minio-console -n minio -o jsonpath='{.spec.host}')"
echo "API: https://$(oc get route minio-api -n minio -o jsonpath='{.spec.host}')"
```

### Access MinIO

- **Console UI**: `https://<console-route-url>`
- **Username**: `minio`
- **Password**: `minio123`

---

## Method 2: Operator-Based Deployment

This method uses the Kubernetes Operator pattern. **Requires building and pushing a container image.**

### Prerequisites

- Docker or Podman installed
- Access to a container registry (quay.io, Docker Hub, etc.)
- OpenShift cluster with admin access

### Step 1: Build the Operator Image

```bash
# Build the operator image
make docker-build IMG=quay.io/<your-username>/minio-operator:v0.1.0

# Push to your registry
make docker-push IMG=quay.io/<your-username>/minio-operator:v0.1.0
```

**Alternative: Build with Podman**

```bash
# Build with podman
podman build -t quay.io/<your-username>/minio-operator:v0.1.0 .

# Push to registry
podman push quay.io/<your-username>/minio-operator:v0.1.0
```

### Step 2: Deploy the Operator

```bash
# Install CRD
oc apply -f config/crd/bases/storage.example.com_minios.yaml

# Deploy operator with your image
make deploy IMG=quay.io/<your-username>/minio-operator:v0.1.0
```

### Step 3: Create a MinIO Instance

```bash
# Create namespace
oc new-project minio

# Create MinIO instance
oc apply -f config/samples/storage_v1alpha1_minio.yaml
```

### Step 4: Verify

```bash
# Check operator is running
oc get pods -n minio-operator-system

# Check MinIO instance
oc get minios -n minio
oc get all,pvc,route -n minio
```

---

## Comparison

| Feature | Direct Deployment | Operator-Based |
|---------|------------------|----------------|
| **Setup Time** | < 1 minute | ~10 minutes |
| **Prerequisites** | oc CLI only | Docker/Podman, Registry access |
| **Image Build Required** | ❌ No | ✅ Yes |
| **Complexity** | Low | Medium |
| **Management** | Manual | Declarative (CRs) |
| **Multiple Instances** | Manual YAML | Easy with CRs |
| **Production Ready** | ✅ Yes | ✅ Yes |

---

## Troubleshooting

### Direct Deployment Issues

**Pod not starting:**
```bash
oc logs -n minio -l app=minio
oc describe pod -n minio -l app=minio
```

**PVC not binding:**
```bash
oc get pvc -n minio
oc describe pvc minio-pvc -n minio
# Check if you have a default storage class
oc get storageclass
```

### Operator Deployment Issues

**Operator pod crashes:**
```bash
# Check operator logs
oc logs -n minio-operator-system deployment/minio-operator-controller-manager

# Common issue: Image not found
# Solution: Verify you pushed the image to your registry
```

**MinIO instance not created:**
```bash
# Check if CRD is installed
oc get crd minios.storage.example.com

# Check operator logs
oc logs -n minio-operator-system -l control-plane=controller-manager
```

---

## Recommendations

### For Development/Testing
- ✅ Use **Method 1** (Direct Deployment)
- Fast, simple, no image building required

### For Production (Single Instance)
- ✅ Use **Method 1** (Direct Deployment)
- Same reliability, less complexity

### For Production (Multiple Instances)
- ✅ Use **Method 2** (Operator-Based)
- Easier to manage multiple MinIO deployments
- Declarative management through CRs

### For Learning Operators
- ✅ Use **Method 2** (Operator-Based)
- Great way to understand Kubernetes Operators

---

## Quick Commands Reference

### Direct Deployment
```bash
# Deploy
./deploy-simple.sh

# Access
oc get route -n minio

# Delete
oc delete all,pvc,route,secret -n minio -l app=minio
oc delete project minio
```

### Operator Deployment
```bash
# Build & Deploy Operator
make docker-build docker-push deploy IMG=quay.io/<user>/minio-operator:v0.1.0

# Create MinIO Instance
oc apply -f config/samples/storage_v1alpha1_minio.yaml

# Delete MinIO Instance
oc delete -f config/samples/storage_v1alpha1_minio.yaml

# Uninstall Operator
make undeploy
```

---

## Next Steps

After successful deployment:

1. **Access the Console** - Use the route URL to open MinIO console in browser
2. **Test S3 API** - Use MinIO client (mc) or AWS CLI to test object storage
3. **Create Buckets** - Create buckets through console or API
4. **Configure Application** - Point your application to the MinIO S3 endpoint

### Example: Using MinIO Client

```bash
# Install mc
# Download from https://min.io/docs/minio/linux/reference/minio-mc.html

# Configure
mc alias set myminio https://$(oc get route minio-api -n minio -o jsonpath='{.spec.host}') minio minio123

# Create bucket
mc mb myminio/mybucket

# Upload file
echo "test" > test.txt
mc cp test.txt myminio/mybucket/

# List objects
mc ls myminio/mybucket
```

---

## Support

If you continue to have issues:

1. Check the deployment logs: `oc logs -n minio -l app=minio`
2. Review the troubleshooting section above
3. Verify your OpenShift cluster has:
   - Default storage class configured
   - Sufficient resources
   - Network policies allow pod communication

For operator-specific issues:
- Ensure the image was successfully pushed to your registry
- Verify RBAC permissions are correctly set
- Check operator logs for detailed error messages

