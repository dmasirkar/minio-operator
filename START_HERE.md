# ✅ MinIO Deployment - START HERE

## The Problem

The operator-based deployment requires building a Docker image first, which wasn't mentioned clearly in the initial setup.

## The Solution - What Works Right Now

### Option 1: Quick Deploy (Recommended) 🚀

**This works immediately without any additional setup!**

```bash
./deploy-simple.sh
```

**That's it!** MinIO will be deployed and ready in about 30-60 seconds.

### Option 2: Manual Deploy

If you prefer manual control:

```bash
oc new-project minio
oc apply -f - <<EOF
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: minio-pvc
spec:
  accessModes: [ReadWriteOnce]
  resources:
    requests:
      storage: 20Gi
---
apiVersion: v1
kind: Secret
metadata:
  name: minio-secret
stringData:
  minio_root_user: "minio"
  minio_root_password: "minio123"
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: minio
spec:
  replicas: 1
  selector:
    matchLabels:
      app: minio
  strategy:
    type: Recreate
  template:
    metadata:
      labels:
        app: minio
    spec:
      containers:
      - name: minio
        image: quay.io/minio/minio:latest
        args: [server, /data, --console-address, :9090]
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
          name: api
        - containerPort: 9090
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
spec:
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
```

## After Deployment

### Get Access URLs

```bash
# Console UI
echo "Console: https://$(oc get route minio-console -n minio -o jsonpath='{.spec.host}')"

# S3 API
echo "API: https://$(oc get route minio-api -n minio -o jsonpath='{.spec.host}')"
```

### Login Credentials

- **Username**: `minio`
- **Password**: `minio123`

### Verify Everything is Working

```bash
# Check status
oc get all,pvc,route -n minio

# Or use the verification script
./verify-deployment.sh
```

## What About the Operator?

The operator-based approach **requires building a Docker image first**. This is explained in:
- [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) - Full detailed instructions
- [README.md](README.md) - Complete documentation

**To use the operator approach:**
1. You need Docker or Podman installed
2. You need access to a container registry (quay.io, Docker Hub, etc.)
3. Build the operator image: `make docker-build IMG=<your-registry>/minio-operator:v0.1.0`
4. Push to registry: `make docker-push IMG=<your-registry>/minio-operator:v0.1.0`  
5. Deploy: `make deploy IMG=<your-registry>/minio-operator:v0.1.0`

**But you don't need the operator for MinIO to work!** The direct deployment above is production-ready.

## Quick Reference

| What | Command |
|------|---------|
| Deploy MinIO | `./deploy-simple.sh` |
| Check status | `oc get all,pvc,route -n minio` |
| Get console URL | `oc get route minio-console -n minio` |
| View logs | `oc logs -n minio -l app=minio` |
| Delete everything | `oc delete project minio` |

## Troubleshooting

### Pod not starting?

```bash
oc logs -n minio -l app=minio
oc describe pod -n minio -l app=minio
```

### PVC not binding?

```bash
oc get storageclass
# If no default storage class, you may need to specify one
```

### Can't access routes?

```bash
oc get route -n minio
# Make sure routes show a HOST/PORT value
```

## Summary

✅ **What works now**: `./deploy-simple.sh`  
⏱️ **How long**: < 1 minute  
🔧 **Requirements**: Just `oc` CLI and OpenShift access  
📝 **Production ready**: Yes  

For more advanced options or to use the operator pattern, see [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md).

