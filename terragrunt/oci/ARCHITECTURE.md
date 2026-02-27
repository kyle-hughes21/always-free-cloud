# Modular Architecture Guide

## Overview

The OCI infrastructure is now split into three layers:

```
┌─────────────────────────────────────────────────┐
│  Layer 1: compute_base                          │
│  - Creates OCI compute instances                │
│  - Network Security Groups                      │
│  - Base OS (Ubuntu 22.04)                       │
│  - Can be 1 or multiple instances               │
└─────────────────────────────────────────────────┘
                      │
        ┌─────────────┴─────────────┐
        │                           │
┌───────▼──────────┐      ┌────────▼─────────┐
│  Layer 2: k3s    │      │ Layer 2:         │
│  workload        │      │ minecraft_server │
│                  │      │ workload         │
│  - K8s cluster   │      │ - ATM10 server   │
│  - Multi-node    │      │ - Single node    │
│  - enabled=true  │      │ - enabled=true   │
│  OR false        │      │  OR false        │
└──────────────────┘      └──────────────────┘
```

## Principles

1. **Compute Base** - Provisions raw compute resources
2. **Workload Modules** - Install software on compute instances
3. **Mutual Exclusivity** - Only ONE workload enabled at a time
4. **Reusability** - Switch workloads without recreating instances

## Module Structure

### compute_base
- **Purpose**: Create OCI compute instances
- **Inputs**: instance_count, OCPU, memory, storage
- **Outputs**: instance IDs, IPs, NSG ID
- **Always deployed**: Yes

### minecraft_server
- **Purpose**: Install ATM10 Minecraft on compute
- **Inputs**: enabled (true/false), compute outputs
- **Enabled when**: MINECRAFT_ENABLED=true
- **Installs**: Minecraft, backups, systemd service

### k3s  
- **Purpose**: Install Kubernetes cluster on compute
- **Inputs**: enabled (true/false), compute outputs
- **Enabled when**: K3S_ENABLED=true
- **Installs**: K3s control plane + workers

## Directory Structure

```
terragrunt/oci/
├── network/              # VCN, subnets (shared)
├── compute_base/         # Base compute instances
│   └── terragrunt.hcl   
├── minecraft_server/     # Minecraft workload
│   ├── terragrunt.hcl   # enabled = MINECRAFT_ENABLED
│   └── .env             # Configuration
└── k3s/                  # K3s workload
    └── terragrunt.hcl   # enabled = K3S_ENABLED
```

## Deployment Flow

### Initial Deployment

```bash
cd terragrunt/oci

# 1. Deploy network (first time only)
cd network
source ../minecraft_server/.env
terragrunt apply

# 2. Deploy compute base
cd ../compute_base
source ../minecraft_server/.env
terragrunt apply

# 3. Deploy Minecraft workload (if MINECRAFT_ENABLED=true)
cd ../minecraft_server
source .env
terragrunt apply

# 4. Deploy K3s workload (if K3S_ENABLED=true)
cd ../k3s
source ../minecraft_server/.env
terragrunt apply
```

### Switch from Minecraft to K3s

```bash
cd terragrunt/oci/minecraft_server

# 1. Update .env
nano .env
# Change:
#   export MINECRAFT_ENABLED="false"
#   export K3S_ENABLED="true"

# 2. Destroy Minecraft workload
source .env
terragrunt destroy

# 3. Deploy K3s workload
cd ../k3s
source ../minecraft_server/.env
terragrunt apply
```

**Note**: Compute base stays running! Only the workload changes.

### Switch from K3s to Minecraft

```bash
cd terragrunt/oci/minecraft_server

# 1. Update .env
nano .env
# Change:
#   export MINECRAFT_ENABLED="true"
#   export K3S_ENABLED="false"

# 2. Destroy K3s workload
cd ../k3s
source ../minecraft_server/.env
terragrunt destroy

# 3. Deploy Minecraft workload
cd ../minecraft_server
source .env
terragrunt apply
```

## Configuration

### In `.env` file:

```bash
# Compute Base (always active)
export INSTANCE_COUNT="1"        # 1-4 instances
export TOTAL_OCPU="4"            # Total OCPUs across all instances
export TOTAL_MEMORY_GB="24"      # Total RAM across all instances
export TOTAL_STORAGE_GB="100"    # Total storage across all instances

# Workload Selection (ONLY ONE = true)
export MINECRAFT_ENABLED="true"   # Enable Minecraft
export K3S_ENABLED="false"        # Enable K3s

# Minecraft Config (if MINECRAFT_ENABLED=true)
export MINECRAFT_SERVER_NAME="atm10-server"
export MINECRAFT_MAX_MEMORY="20G"
# ... other Minecraft settings ...

# K3s Config (if K3S_ENABLED=true)
export K3S_CLUSTER_NAME="oracle-k3s"
# ... other K3s settings ...
```

## Resource Allocation

### Single Instance (Minecraft recommended)
```bash
INSTANCE_COUNT=1
TOTAL_OCPU=4
TOTAL_MEMORY_GB=24
TOTAL_STORAGE_GB=100

→ 1 instance with 4 OCPU, 24GB RAM, 100GB storage
```

### Multi-Instance (K3s recommended)
```bash
INSTANCE_COUNT=3
TOTAL_OCPU=4
TOTAL_MEMORY_GB=24
TOTAL_STORAGE_GB=150

→ 3 instances with:
  - Instance 1: 1 OCPU, 8GB RAM, 50GB storage (control plane)
  - Instance 2: 1 OCPU, 8GB RAM, 50GB storage (worker)
  - Instance 3: 2 OCPU, 8GB RAM, 50GB storage (worker)
```

## Benefits

1. **No Rebuild**: Switch workloads without recreating instances
2. **Cost Efficient**: Reuse compute for different purposes
3. **Clean Separation**: Compute vs. workload concerns
4. **Easy Testing**: Enable/disable workloads quickly
5. **Mutual Exclusivity**: Prevent conflicts between workloads

## Validation

```bash
# Check what's enabled
cd terragrunt/oci/compute_base
terragrunt output

cd ../minecraft_server
terragrunt output  # Shows "enabled = true" or "false"

cd ../k3s
terragrunt output  # Shows "enabled = true" or "false"
```

## Troubleshooting

### Both Workloads Enabled
**Error**: Resources conflict
**Solution**: Set only ONE to enabled=true in .env

### Workload Won't Install
**Error**: Can't SSH to instance
**Solution**: Check compute_base outputs, verify instance is running

### Need to Change Instance Count
**Solution**: Destroy workloads, update compute_base, redeploy workloads

## Examples

### Scenario 1: Minecraft Server
```bash
INSTANCE_COUNT=1
MINECRAFT_ENABLED=true
K3S_ENABLED=false
```
**Result**: Single 4 OCPU / 24GB instance running Minecraft

### Scenario 2: K3s Cluster
```bash
INSTANCE_COUNT=3
MINECRAFT_ENABLED=false
K3S_ENABLED=true
```
**Result**: 3-node K8s cluster with distributed resources

### Scenario 3: Development Testing
```bash
INSTANCE_COUNT=1
MINECRAFT_ENABLED=false
K3S_ENABLED=false
```
**Result**: Bare instance for custom experimentation

---

**Last Updated**: 2024-12-23
