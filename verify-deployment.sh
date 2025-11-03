#!/bin/bash

# MinIO Operator - Deployment Verification Script
# This script verifies that the MinIO operator and MinIO instance are properly deployed

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

NAMESPACE="${1:-minio}"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}MinIO Deployment Verification${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Function to check status
check_status() {
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ PASS${NC}"
        return 0
    else
        echo -e "${RED}✗ FAIL${NC}"
        return 1
    fi
}

# 1. Check if namespace exists
echo -n "1. Checking if namespace '$NAMESPACE' exists... "
oc get namespace "$NAMESPACE" &> /dev/null
check_status

# 2. Check if CRD is installed
echo -n "2. Checking if MinIO CRD is installed... "
oc get crd minios.storage.example.com &> /dev/null
check_status

# 3. Check if MinIO CR exists
echo -n "3. Checking if MinIO custom resource exists... "
MINIO_COUNT=$(oc get minios -n "$NAMESPACE" --no-headers 2>/dev/null | wc -l)
if [ "$MINIO_COUNT" -gt 0 ]; then
    echo -e "${GREEN}✓ PASS${NC} (Found $MINIO_COUNT instance(s))"
else
    echo -e "${YELLOW}✗ WARNING${NC} (No MinIO instances found)"
fi

# 4. Check if PVC is created and bound
echo -n "4. Checking if PVC exists and is bound... "
PVC_STATUS=$(oc get pvc -n "$NAMESPACE" -o jsonpath='{.items[*].status.phase}' 2>/dev/null | grep -o "Bound" | head -1)
if [ "$PVC_STATUS" == "Bound" ]; then
    echo -e "${GREEN}✓ PASS${NC}"
else
    echo -e "${RED}✗ FAIL${NC} (PVC not bound)"
fi

# 5. Check if Secret is created
echo -n "5. Checking if MinIO secret exists... "
oc get secret -n "$NAMESPACE" -l app.kubernetes.io/name=minio &> /dev/null
check_status

# 6. Check if Deployment exists
echo -n "6. Checking if MinIO deployment exists... "
oc get deployment -n "$NAMESPACE" -l app.kubernetes.io/name=minio &> /dev/null
check_status

# 7. Check if pods are running
echo -n "7. Checking if MinIO pods are running... "
POD_STATUS=$(oc get pods -n "$NAMESPACE" -l app.kubernetes.io/name=minio -o jsonpath='{.items[*].status.phase}' 2>/dev/null | grep -o "Running" | head -1)
if [ "$POD_STATUS" == "Running" ]; then
    echo -e "${GREEN}✓ PASS${NC}"
else
    echo -e "${RED}✗ FAIL${NC} (Pods not running)"
fi

# 8. Check if Service exists
echo -n "8. Checking if MinIO service exists... "
oc get service -n "$NAMESPACE" -l app.kubernetes.io/name=minio &> /dev/null
check_status

# 9. Check if Routes exist
echo -n "9. Checking if API route exists... "
oc get route -n "$NAMESPACE" | grep -q "api"
check_status

echo -n "10. Checking if Console route exists... "
oc get route -n "$NAMESPACE" | grep -q "console"
check_status

echo ""
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Resource Details${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Display MinIO instances
echo -e "${YELLOW}MinIO Instances:${NC}"
oc get minios -n "$NAMESPACE" 2>/dev/null || echo "  No MinIO instances found"
echo ""

# Display pods
echo -e "${YELLOW}Pods:${NC}"
oc get pods -n "$NAMESPACE" -l app.kubernetes.io/name=minio 2>/dev/null || echo "  No MinIO pods found"
echo ""

# Display PVCs
echo -e "${YELLOW}Persistent Volume Claims:${NC}"
oc get pvc -n "$NAMESPACE" 2>/dev/null || echo "  No PVCs found"
echo ""

# Display routes
echo -e "${YELLOW}Routes:${NC}"
ROUTES=$(oc get routes -n "$NAMESPACE" 2>/dev/null)
if [ $? -eq 0 ]; then
    echo "$ROUTES"
    echo ""
    
    # Get route URLs
    API_ROUTE=$(oc get route -n "$NAMESPACE" -o jsonpath='{.items[?(@.metadata.name contains "api")].spec.host}' 2>/dev/null)
    CONSOLE_ROUTE=$(oc get route -n "$NAMESPACE" -o jsonpath='{.items[?(@.metadata.name contains "console")].spec.host}' 2>/dev/null)
    
    if [ -n "$API_ROUTE" ]; then
        echo -e "${GREEN}API Endpoint:${NC} https://$API_ROUTE"
    fi
    if [ -n "$CONSOLE_ROUTE" ]; then
        echo -e "${GREEN}Console URL:${NC} https://$CONSOLE_ROUTE"
    fi
else
    echo "  No routes found"
fi
echo ""

# Get credentials from sample CR
echo -e "${YELLOW}Default Credentials (from sample CR):${NC}"
echo "  Username: minio"
echo "  Password: minio123"
echo "  (Update these in your MinIO CR for production use)"
echo ""

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Health Check${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Check pod readiness
POD_NAME=$(oc get pods -n "$NAMESPACE" -l app.kubernetes.io/name=minio -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
if [ -n "$POD_NAME" ]; then
    echo "Checking pod readiness for: $POD_NAME"
    READY=$(oc get pod "$POD_NAME" -n "$NAMESPACE" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null)
    if [ "$READY" == "True" ]; then
        echo -e "${GREEN}✓ Pod is ready${NC}"
    else
        echo -e "${RED}✗ Pod is not ready${NC}"
        echo ""
        echo "Pod events:"
        oc get events -n "$NAMESPACE" --field-selector involvedObject.name="$POD_NAME" --sort-by='.lastTimestamp' | tail -5
    fi
else
    echo -e "${RED}✗ No MinIO pods found${NC}"
fi
echo ""

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Quick Actions${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""
echo "View logs:"
echo "  oc logs -n $NAMESPACE -l app.kubernetes.io/name=minio -f"
echo ""
echo "Describe MinIO instance:"
echo "  oc describe minio -n $NAMESPACE"
echo ""
echo "Access MinIO Console:"
if [ -n "$CONSOLE_ROUTE" ]; then
    echo "  https://$CONSOLE_ROUTE"
else
    echo "  Route not found. Use port-forward: oc port-forward -n $NAMESPACE svc/\$(oc get svc -n $NAMESPACE -o name | head -1) 9090:9090"
fi
echo ""
echo "Test S3 API with MinIO client (mc):"
if [ -n "$API_ROUTE" ]; then
    echo "  mc alias set myminio https://$API_ROUTE minio minio123"
    echo "  mc ls myminio"
else
    echo "  Route not found. Configure after setting up port-forward."
fi
echo ""

echo -e "${GREEN}Verification complete!${NC}"

