#!/bin/bash
set -e

# Simple MinIO Deployment Script (No Operator Required)
# This deploys MinIO directly using the Helm chart without needing the operator

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if oc is installed
if ! command -v oc &> /dev/null; then
    print_error "oc command not found. Please install the OpenShift CLI."
    exit 1
fi

# Check if we're logged in
if ! oc whoami &> /dev/null; then
    print_error "Not logged in to OpenShift. Please run 'oc login' first."
    exit 1
fi

# Check if helm is installed
if ! command -v helm &> /dev/null; then
    print_error "Helm not found. Installing directly with oc instead..."
    HELM_AVAILABLE=false
else
    HELM_AVAILABLE=true
fi

PROJECT_NAME="${1:-minio}"
MINIO_NAME="${2:-minio-sample}"

print_info "Deploying MinIO to project: $PROJECT_NAME"

# Create project
if oc get project "$PROJECT_NAME" &> /dev/null; then
    print_info "Project $PROJECT_NAME already exists"
else
    print_info "Creating project $PROJECT_NAME"
    oc new-project "$PROJECT_NAME"
fi

# Switch to project
oc project "$PROJECT_NAME"

if [ "$HELM_AVAILABLE" = true ]; then
    # Deploy using Helm
    print_info "Deploying MinIO using Helm..."
    helm upgrade --install "$MINIO_NAME" ./helm-charts/minio \
        --namespace "$PROJECT_NAME" \
        --create-namespace
else
    # Deploy using rendered templates
    print_info "Deploying MinIO using rendered Kubernetes manifests..."
    
    # Create a temporary directory for rendered manifests
    TEMP_DIR=$(mktemp -d)
    
    # Render templates manually (simplified)
    RELEASE_NAME="$MINIO_NAME"
    
    # Create PVC
    cat > "$TEMP_DIR/pvc.yaml" <<EOF
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: ${RELEASE_NAME}-pvc
  namespace: ${PROJECT_NAME}
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 20Gi
  volumeMode: Filesystem
EOF

    # Create Secret
    cat > "$TEMP_DIR/secret.yaml" <<EOF
apiVersion: v1
kind: Secret
metadata:
  name: ${RELEASE_NAME}-secret
  namespace: ${PROJECT_NAME}
type: Opaque
stringData:
  minio_root_user: "minio"
  minio_root_password: "minio123"
EOF

    # Create Deployment
    cat > "$TEMP_DIR/deployment.yaml" <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: ${RELEASE_NAME}
  namespace: ${PROJECT_NAME}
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
        imagePullPolicy: IfNotPresent
        args:
          - server
          - /data
          - --console-address
          - :9090
        env:
          - name: MINIO_ROOT_USER
            valueFrom:
              secretKeyRef:
                name: ${RELEASE_NAME}-secret
                key: minio_root_user
          - name: MINIO_ROOT_PASSWORD
            valueFrom:
              secretKeyRef:
                name: ${RELEASE_NAME}-secret
                key: minio_root_password
        ports:
          - name: api
            containerPort: 9000
            protocol: TCP
          - name: console
            containerPort: 9090
            protocol: TCP
        livenessProbe:
          tcpSocket:
            port: 9000
          initialDelaySeconds: 30
          periodSeconds: 5
          timeoutSeconds: 1
          successThreshold: 1
          failureThreshold: 3
        readinessProbe:
          tcpSocket:
            port: 9000
          initialDelaySeconds: 5
          periodSeconds: 5
          timeoutSeconds: 1
          successThreshold: 1
          failureThreshold: 3
        resources:
          limits:
            cpu: 250m
            memory: 1Gi
          requests:
            cpu: 20m
            memory: 100Mi
        volumeMounts:
          - name: data
            mountPath: /data
            subPath: minio
      volumes:
        - name: data
          persistentVolumeClaim:
            claimName: ${RELEASE_NAME}-pvc
      restartPolicy: Always
EOF

    # Create Service
    cat > "$TEMP_DIR/service.yaml" <<EOF
apiVersion: v1
kind: Service
metadata:
  name: ${RELEASE_NAME}-service
  namespace: ${PROJECT_NAME}
spec:
  type: ClusterIP
  ports:
    - port: 9000
      targetPort: api
      protocol: TCP
      name: api
    - port: 9090
      targetPort: console
      protocol: TCP
      name: console
  selector:
    app: minio
EOF

    # Create API Route
    cat > "$TEMP_DIR/route-api.yaml" <<EOF
apiVersion: route.openshift.io/v1
kind: Route
metadata:
  name: ${RELEASE_NAME}-api
  namespace: ${PROJECT_NAME}
spec:
  to:
    kind: Service
    name: ${RELEASE_NAME}-service
    weight: 100
  port:
    targetPort: api
  tls:
    termination: edge
    insecureEdgeTerminationPolicy: Redirect
  wildcardPolicy: None
EOF

    # Create Console Route
    cat > "$TEMP_DIR/route-console.yaml" <<EOF
apiVersion: route.openshift.io/v1
kind: Route
metadata:
  name: ${RELEASE_NAME}-console
  namespace: ${PROJECT_NAME}
spec:
  to:
    kind: Service
    name: ${RELEASE_NAME}-service
    weight: 100
  port:
    targetPort: console
  tls:
    termination: edge
    insecureEdgeTerminationPolicy: Redirect
  wildcardPolicy: None
EOF

    # Apply all manifests
    oc apply -f "$TEMP_DIR/pvc.yaml"
    oc apply -f "$TEMP_DIR/secret.yaml"
    oc apply -f "$TEMP_DIR/deployment.yaml"
    oc apply -f "$TEMP_DIR/service.yaml"
    oc apply -f "$TEMP_DIR/route-api.yaml"
    oc apply -f "$TEMP_DIR/route-console.yaml"
    
    # Clean up
    rm -rf "$TEMP_DIR"
fi

print_info "Waiting for MinIO to be ready..."
sleep 5

# Wait for pod to be ready
TIMEOUT=300
ELAPSED=0
while [ $ELAPSED -lt $TIMEOUT ]; do
    if oc get pods -n "$PROJECT_NAME" -l app=minio 2>/dev/null | grep -q "Running"; then
        print_info "MinIO is running!"
        break
    fi
    sleep 5
    ELAPSED=$((ELAPSED + 5))
    echo -n "."
done
echo ""

if [ $ELAPSED -ge $TIMEOUT ]; then
    print_error "Timeout waiting for MinIO. Check status with: oc get pods -n $PROJECT_NAME"
    exit 1
fi

# Get access information
print_info "============================================"
print_info "MinIO deployed successfully!"
print_info "============================================"

sleep 3

CONSOLE_ROUTE=$(oc get route -n "$PROJECT_NAME" ${MINIO_NAME}-console -o jsonpath='{.spec.host}' 2>/dev/null || echo "Not available yet")
API_ROUTE=$(oc get route -n "$PROJECT_NAME" ${MINIO_NAME}-api -o jsonpath='{.spec.host}' 2>/dev/null || echo "Not available yet")

echo ""
print_info "Access Information:"
echo "  Console URL: https://$CONSOLE_ROUTE"
echo "  API URL:     https://$API_ROUTE"
echo ""
print_info "Default Credentials:"
echo "  Username: minio"
echo "  Password: minio123"
echo ""
print_info "To view all resources:"
echo "  oc get all,pvc,route,secret -n $PROJECT_NAME"
echo ""

