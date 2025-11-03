#!/bin/bash
set -e

# MinIO Operator Deployment Script for OpenShift
# This script automates the deployment of the MinIO Operator and a sample MinIO instance

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if oc is installed
if ! command -v oc &> /dev/null; then
    print_error "oc command not found. Please install the OpenShift CLI."
    exit 1
fi

# Check if we're logged in to OpenShift
if ! oc whoami &> /dev/null; then
    print_error "Not logged in to OpenShift. Please run 'oc login' first."
    exit 1
fi

print_info "Starting MinIO Operator deployment..."

# Step 1: Create project
PROJECT_NAME="${1:-minio}"
print_info "Creating project: $PROJECT_NAME"
if oc get project "$PROJECT_NAME" &> /dev/null; then
    print_warn "Project $PROJECT_NAME already exists. Using existing project."
else
    oc new-project "$PROJECT_NAME"
fi

# Step 2: Install CRD
print_info "Installing MinIO CRD..."
oc apply -f config/crd/bases/storage.example.com_minios.yaml

# Step 3: Deploy RBAC resources
print_info "Deploying RBAC resources..."
oc apply -k config/rbac -n "$PROJECT_NAME"

# Step 4: Deploy operator (if manager.yaml exists, otherwise skip)
if [ -f "config/manager/manager.yaml" ]; then
    print_info "Deploying operator manager..."
    oc apply -f config/manager/manager.yaml -n "$PROJECT_NAME"
else
    print_warn "Manager deployment not found. You may need to build and deploy the operator manually."
    print_info "To build and deploy, run:"
    print_info "  make docker-build IMG=<your-registry>/minio-operator:latest"
    print_info "  make docker-push IMG=<your-registry>/minio-operator:latest"
    print_info "  make deploy IMG=<your-registry>/minio-operator:latest"
fi

# Step 5: Deploy MinIO instance
print_info "Deploying MinIO instance..."
oc apply -f config/samples/storage_v1alpha1_minio.yaml -n "$PROJECT_NAME"

# Step 6: Wait for deployment
print_info "Waiting for MinIO deployment to be ready..."
sleep 5

# Wait up to 5 minutes for the pod to be ready
TIMEOUT=300
ELAPSED=0
while [ $ELAPSED -lt $TIMEOUT ]; do
    if oc get pods -n "$PROJECT_NAME" -l app.kubernetes.io/name=minio 2>/dev/null | grep -q "Running"; then
        print_info "MinIO pod is running!"
        break
    fi
    sleep 5
    ELAPSED=$((ELAPSED + 5))
    echo -n "."
done
echo ""

if [ $ELAPSED -ge $TIMEOUT ]; then
    print_warn "Timeout waiting for MinIO pod. Check the status with: oc get pods -n $PROJECT_NAME"
else
    # Step 7: Get access information
    print_info "============================================"
    print_info "MinIO Operator deployed successfully!"
    print_info "============================================"
    
    # Wait a bit for routes to be created
    sleep 5
    
    # Get route URLs
    CONSOLE_ROUTE=$(oc get route -n "$PROJECT_NAME" minio-sample-console -o jsonpath='{.spec.host}' 2>/dev/null || echo "Not available yet")
    API_ROUTE=$(oc get route -n "$PROJECT_NAME" minio-sample-api -o jsonpath='{.spec.host}' 2>/dev/null || echo "Not available yet")
    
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
    print_info "To view logs:"
    echo "  oc logs -n $PROJECT_NAME -l app.kubernetes.io/name=minio"
    echo ""
    print_info "To delete the deployment:"
    echo "  oc delete -f config/samples/storage_v1alpha1_minio.yaml -n $PROJECT_NAME"
    echo ""
fi

