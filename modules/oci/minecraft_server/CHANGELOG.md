# Changelog

All notable changes to the OCI Minecraft Server module will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2024-12-21

### Added
- Initial release of the Minecraft Server module for Oracle Cloud Infrastructure
- Support for All the Mods 10 (ATM10) modpack deployment
- Automated server installation via cloud-init
- Always Free Tier optimization (4 vCPU, 24GB RAM, ARM64)
- NeoForge 1.21.1 with Minecraft 1.21.1 support
- Systemd service management for Minecraft server
- Automatic backup functionality to OCI Object Storage
- Configurable backup scheduling with cron
- Object Storage lifecycle policies for backup retention
- Backup restoration scripts
- Mod synchronization from Object Storage
- Tailscale integration for private network access
- Network Security Groups with configurable firewall rules
- SSH access control with IP restrictions
- Custom server.properties override support
- Operator (ops) list configuration
- Optimized JVM flags (Aikar's flags) for modded servers
- Dynamic Group and IAM policies for instance principal authentication
- Support for additional TCP/UDP ports (e.g., voice chat mods)
- Ubuntu 22.04 ARM64 base image
- Comprehensive outputs for server management
- Built-in UFW firewall configuration
- Auto-recovery configuration for instance failures

### Configuration Options
- Configurable OCPU and memory allocation (1-4 OCPU, 1-24GB RAM)
- Configurable boot volume size (50-200GB)
- Adjustable Java heap size (min/max memory)
- Custom server.properties overrides
- Operator list management
- Network access control (admin and game IPs)
- Backup schedule customization
- Backup retention period configuration
- Optional Tailscale integration
- Optional auto-shutdown (placeholder for future implementation)
- Resource tagging support

### Documentation
- Comprehensive README with usage examples
- Quick start guide
- Performance tuning recommendations
- Cost analysis breakdown
- Security best practices
- Troubleshooting guide
- Server management instructions
- Backup and restore procedures
- Multiple deployment examples (basic, private, custom, minimal)

### Infrastructure
- OCI Compute instance with flexible shape
- OCI Object Storage bucket for backups
- Network Security Group with ingress/egress rules
- Dynamic Group for instance authentication
- IAM policies for object storage access
- Availability domain auto-selection
- Public IP assignment
- Cloud-init based provisioning

### Scripts
- Bootstrap script for initial server setup
- Backup script with OCI Object Storage integration
- Restore script for world recovery
- Mod refresh script for mod synchronization

### Security
- Network Security Groups for traffic control
- IP-based access restrictions for SSH and game ports
- Instance principal authentication for OCI API
- Private networking support via Tailscale
- Firewall configuration with UFW
- No hardcoded credentials
- Sensitive variable marking for secrets

### Performance
- Optimized JVM flags for modded Minecraft
- G1GC garbage collector configuration
- Memory tuning for large modpacks
- ARM64 architecture optimization
- Configurable view and simulation distance

## [Unreleased]

### Planned Features
- Auto-shutdown when no players are online
- Player activity monitoring
- Automated mod updates from CurseForge
- Discord webhook notifications
- Performance metrics collection
- Grafana Cloud integration
- Multi-world support
- Automated server version updates
- RCON support for remote administration
- DynMap integration
- Automated whitelist management
- Plugin for server statistics

---

## Version History

- **1.0.0** - Initial release with ATM10 support, automated backups, and Tailscale integration