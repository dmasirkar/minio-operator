# Changelog

All notable changes to the MinIO Operator project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2025-11-03

### Added
- Initial release of MinIO Operator for OpenShift
- Helm-based operator using Operator SDK v1.33.0
- Custom Resource Definition (CRD) for MinIO instances
- Automated deployment of MinIO S3 storage on OpenShift 4.x
- Support for persistent volume claims (PVC) with configurable storage size
- Automatic secret management for MinIO credentials
- Service creation for API (port 9000) and Console (port 9090)
- OpenShift Route support for external access with TLS
- Configurable resource limits (CPU, memory)
- Health probes (liveness and readiness)
- Comprehensive documentation:
  - README.md with full operator documentation
  - QUICKSTART.md for fast deployment
  - Example configurations for different use cases
  - Deployment script (deploy.sh) for automated setup
- Example MinIO configurations:
  - Minimal deployment
  - Development environment
  - Production environment
  - Large storage deployment
- Makefile with common operator tasks
- Support for custom hostnames on routes
- Node selectors and affinity configuration
- Customizable health check parameters

### Features
- **Easy Deployment**: Single CR to deploy complete MinIO infrastructure
- **Storage Management**: Automatic PVC creation with configurable size and storage class
- **Security**: Built-in secret management and TLS-enabled routes
- **Flexibility**: Highly customizable through CR specifications
- **OpenShift Native**: Designed specifically for OpenShift with Route support
- **Production Ready**: Resource limits, health checks, and best practices

### Documentation
- Comprehensive README with installation and usage instructions
- Quick start guide for rapid deployment
- Multiple example configurations
- Troubleshooting section
- Migration guide from manual deployments

### Technical Details
- API Version: storage.example.com/v1alpha1
- Kind: Minio
- Operator SDK: v1.33.0
- Helm Chart: Custom MinIO chart
- Supported OpenShift: 4.x

### Known Limitations
- Single replica deployment (distributed mode not yet supported)
- Requires ReadWriteOnce PVC access mode
- No automatic upgrade mechanism for MinIO version
- No backup/restore automation

## [0.0.1] - Initial Development

### Added
- Project scaffolding with Operator SDK
- Basic Helm chart structure

---

## Release Notes

### Version 0.1.0

This is the initial release of the MinIO Operator for OpenShift. It provides a simple and reliable way to deploy MinIO S3-compatible object storage on OpenShift clusters using the Operator pattern.

**Quick Start:**
```bash
# Clone and deploy
git clone https://github.com/dmasirkar/minio-operator
cd minio-operator
./deploy.sh

# Or manual deployment
oc new-project minio
oc apply -f config/crd/bases/storage.example.com_minios.yaml
oc apply -f config/samples/storage_v1alpha1_minio.yaml
```

**What's Next:**
- Distributed MinIO support (multiple nodes)
- Automated backup and restore
- Monitoring and metrics integration
- Automatic SSL certificate management
- Multi-tenant support

---

## Upgrade Guide

### From Manual Deployment to Operator

If you previously deployed MinIO using manual YAML files:

1. **Backup your data** (important!)
2. **Note your configuration**:
   - Storage size
   - Credentials
   - Custom settings
3. **Remove old deployment**:
   ```bash
   oc delete -f old-deployment.yaml
   ```
4. **Deploy operator** and create MinIO CR with your previous configuration
5. **Verify** that everything works as expected

### Between Operator Versions

Not applicable for initial release. Future versions will include upgrade instructions here.

---

## Contributors

- dmasirkar - Initial work and implementation

## Links

- [GitHub Repository](https://github.com/dmasirkar/minio-operator)
- [MinIO Documentation](https://min.io/docs/)
- [Operator SDK](https://sdk.operatorframework.io/)
- [OpenShift Documentation](https://docs.openshift.com/)

