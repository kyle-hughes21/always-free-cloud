# Oracle Cloud Free Tier - Region Policy

## ⚠️ IMPORTANT: Ashburn Only

**Oracle Cloud Always-Free tier is ONLY available in us-ashburn-1 region.**

### Confirmed Configuration

- **Region**: `us-ashburn-1` (US East - Virginia)
- **Phoenix**: ❌ NOT eligible for always-free
- **Other regions**: ❌ NOT eligible for always-free

### Free Tier Resources (us-ashburn-1 ONLY)

- 4 OCPU Ampere A1 (ARM) instances
- 24 GB RAM total
- 200 GB block storage total
- 10 TB outbound data transfer per month
- 1 flexible load balancer (10 Mbps)

### Current Deployment

✅ **Network**: Deployed in us-ashburn-1
- VCN: always-free-vcn (10.0.0.0/16)
- Public Subnet: 10.0.1.0/24
- Private Subnet: 10.0.10.0/24

⏳ **Compute**: Waiting for capacity in us-ashburn-1

### Do NOT Change Region

Changing region will:
- ❌ Lose free tier eligibility
- ❌ Incur charges
- ❌ Require paid account

### Configuration Verification

```bash
# OCI config
grep region ~/.oci/config
# Should show: region=us-ashburn-1

# Terragrunt env
grep TF_VAR_region always-free-cloud/terragrunt/.env
# Should show: export TF_VAR_region="us-ashburn-1"
```

### If You See Phoenix References

Phoenix (us-phoenix-1) was incorrectly listed as free-tier eligible. It is NOT.

**DO NOT deploy to Phoenix - you will be charged!**

### Resources in Ashburn

```bash
# List VCNs in Ashburn
oci network vcn list --compartment-id "$TF_VAR_compartment_id" --region us-ashburn-1

# List instances in Ashburn
oci compute instance list --compartment-id "$TF_VAR_compartment_id" --region us-ashburn-1
```

### Getting Compute Capacity in Ashburn

The "Out of capacity" error is common. Try:

1. **Different times**: Early morning (3-6 AM ET) or late night (11 PM - 2 AM ET)
2. **Different days**: Weekends often have better availability  
3. **Retry loop**: Use the script in DEPLOYMENT-COMPLETE-STATUS.md
4. **Persistence**: Keep trying - capacity opens regularly

### Summary

- ✅ us-ashburn-1: FREE TIER
- ❌ us-phoenix-1: PAID ONLY
- ❌ All other regions: PAID ONLY

**ALWAYS USE us-ashburn-1 FOR FREE TIER**
