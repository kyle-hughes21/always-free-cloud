# Oracle Cloud Infrastructure (OCI) Setup Guide

Complete step-by-step guide to generate all credentials needed for deploying the Minecraft server.

## Table of Contents

1. [Create OCI Account](#1-create-oci-account)
2. [Generate API Keys](#2-generate-api-keys)
3. [Get Required OCIDs](#3-get-required-ocids)
4. [Get Object Storage Namespace](#4-get-object-storage-namespace)
5. [Create SSH Keys](#5-create-ssh-keys)
6. [Configure Environment](#6-configure-environment)
7. [Test Credentials](#7-test-credentials)
8. [Troubleshooting](#8-troubleshooting)

---

## 1. Create OCI Account

### Step 1.1: Sign Up

1. Go to https://www.oracle.com/cloud/free/
2. Click **"Start for free"**
3. Fill in your details:
   - Email address
   - Country/Territory
   - Name
4. Click **"Verify my email"**
5. Check your email and click the verification link
6. Complete the registration:
   - Choose your **Cloud Account Name** (this becomes part of your tenancy)
   - Choose your **Home Region** (recommend: `us-ashburn-1` or `us-phoenix-1`)
   - Enter payment details (required but won't be charged for free tier)

### Step 1.2: Verify Always Free Resources

After signing up, verify you have access to:

| Resource | Always Free Limit |
|----------|-------------------|
| **Compute** | 4 OCPU + 24GB RAM (ARM Ampere A1) |
| **Block Storage** | 200 GB total |
| **Object Storage** | 20 GB |
| **Outbound Data Transfer** | 10 TB per month |

**Important**: Choose a region that supports ARM instances (Always Free):
- ✅ US East (Ashburn) - `us-ashburn-1`
- ✅ US West (Phoenix) - `us-phoenix-1`
- ✅ Germany Central (Frankfurt) - `eu-frankfurt-1`
- ✅ UK South (London) - `uk-london-1`

---

## 2. Generate API Keys

API keys allow Terraform/Terragrunt to authenticate with OCI without passwords.

### Step 2.1: Generate Key Pair

Open your terminal and run:

```bash
# Create OCI directory
mkdir -p ~/.oci
cd ~/.oci

# Generate private key (2048-bit RSA)
openssl genrsa -out oci_api_key.pem 2048

# Set proper permissions (important for security)
chmod 600 oci_api_key.pem

# Generate public key from private key
openssl rsa -pubout -in oci_api_key.pem -out oci_api_key_public.pem

# View the public key (you'll need this)
cat oci_api_key_public.pem
```

**Expected Output:**
```
-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA...
(multiple lines)
...
-----END PUBLIC KEY-----
```

### Step 2.2: Add Public Key to OCI Console

1. **Log in** to OCI Console: https://cloud.oracle.com
2. Click your **profile icon** (top right) → **"User Settings"**
3. Scroll down to **"Resources"** section (left sidebar)
4. Click **"API Keys"**
5. Click **"Add API Key"**
6. Select **"Paste Public Key"**
7. Paste the contents of `oci_api_key_public.pem`
8. Click **"Add"**

### Step 2.3: Save the Fingerprint

After adding the key, OCI will show a **Configuration File Preview**. 

**Copy the fingerprint** - it looks like:
```
aa:bb:cc:dd:ee:ff:00:11:22:33:44:55:66:77:88:99
```

Save this! You'll need it for the `.env` file.

**Optional**: The preview also shows a sample config - you can save this for reference.

---

## 3. Get Required OCIDs

OCIDs (Oracle Cloud Identifiers) uniquely identify resources. You need several.

### Step 3.1: Get Tenancy OCID

Your **tenancy** is your OCI account.

**Method 1: From Profile**
1. Click your **profile icon** (top right)
2. Click **"Tenancy: <name>"**
3. You'll see **"OCID"** field
4. Click **"Copy"** or **"Show"** then copy

**Method 2: From Navigation**
1. Click **hamburger menu** (☰) → **"Governance & Administration"** → **"Tenancy Details"**
2. Copy the **OCID**

**Format**: `ocid1.tenancy.oc1..aaaaaaaXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX`

### Step 3.2: Get User OCID

Your **user OCID** identifies your account within the tenancy.

1. Click your **profile icon** (top right)
2. Click **"User Settings"** (or your username)
3. You'll see **"OCID"** field at the top
4. Click **"Copy"**

**Format**: `ocid1.user.oc1..aaaaaaaXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX`

### Step 3.3: Create and Get Compartment OCID

**Compartments** organize resources. Create one for your Minecraft server.

**Method: Create New Compartment**
1. Click **hamburger menu** (☰) → **"Identity & Security"** → **"Compartments"**
2. Click **"Create Compartment"**
3. Fill in:
   - **Name**: `minecraft-server` (or your choice)
   - **Description**: `Compartment for ATM10 Minecraft server`
   - **Parent Compartment**: Select your root compartment
4. Click **"Create Compartment"**
5. Click on the newly created compartment
6. Copy the **OCID**

**Format**: `ocid1.compartment.oc1..aaaaaaaXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX`

**Alternative**: You can also use the root compartment (your tenancy OCID), but a separate compartment is cleaner.

---

## 4. Get Object Storage Namespace

The **namespace** is unique to your tenancy and used for Object Storage.

### Step 4.1: Get Namespace from Console

**Method 1: From Tenancy Details**
1. Click **hamburger menu** (☰) → **"Governance & Administration"** → **"Tenancy Details"**
2. Under **"Object Storage Settings"**
3. You'll see **"Object Storage Namespace"**
4. Copy it

**Method 2: From Object Storage**
1. Click **hamburger menu** (☰) → **"Storage"** → **"Object Storage & Archive Storage"** → **"Buckets"**
2. The namespace is shown at the top of the page

**Format**: Usually your tenancy name in lowercase, like: `axzyourtenancy123`

### Step 4.2: Get Namespace via OCI CLI (Alternative)

If you've already installed OCI CLI:

```bash
oci os ns get
```

Output:
```json
{
  "data": "axzyourtenancy123"
}
```

---

## 5. Create SSH Keys

You need SSH keys to access the Minecraft server instance.

### Step 5.1: Generate SSH Key Pair

```bash
# Generate SSH key (if you don't have one)
ssh-keygen -t rsa -b 4096 -C "minecraft-server" -f ~/.ssh/minecraft_oci

# View public key
cat ~/.ssh/minecraft_oci.pub
```

**Expected Output:**
```
ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQC... minecraft-server
```

### Step 5.2: Use Existing Key (Alternative)

If you already have an SSH key:

```bash
# List existing keys
ls -la ~/.ssh/

# Use your existing public key
cat ~/.ssh/id_rsa.pub
```

**Copy the entire public key** - you'll need it for the `.env` file.

---

## 6. Configure Environment

Now combine all credentials into the `.env` file.

### Step 6.1: Create .env File

```bash
cd terragrunt/oci/minecraft_server
cp .env.example .env
nano .env  # or use your preferred editor
```

### Step 6.2: Fill in Credentials

Replace the placeholder values with your actual credentials:

```bash
# ==============================================================================
# OCI CREDENTIALS - REPLACE WITH YOUR VALUES
# ==============================================================================

# From Step 3.1: Tenancy OCID
export TF_VAR_tenancy_ocid="ocid1.tenancy.oc1..aaaaaaaXXXXXXXXXXXXXXXXXXXX"

# From Step 3.2: User OCID
export TF_VAR_user_ocid="ocid1.user.oc1..aaaaaaaXXXXXXXXXXXXXXXXXXXX"

# From Step 2.3: API Key Fingerprint
export TF_VAR_fingerprint="aa:bb:cc:dd:ee:ff:00:11:22:33:44:55:66:77:88:99"

# From Step 2.1: Path to private key
export TF_VAR_private_key_path="~/.oci/oci_api_key.pem"

# From Step 3.3: Compartment OCID
export TF_VAR_compartment_id="ocid1.compartment.oc1..aaaaaaaXXXXXXXXXXXXXXXXXXXX"

# From Step 1.2: Your home region
export TF_VAR_region="us-ashburn-1"

# From Step 4: Object Storage Namespace
export OCI_NAMESPACE="axzyourtenancy123"

# From Step 5: SSH Public Key (entire line)
export TF_VAR_ssh_public_key="ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQC..."

# Your current public IP (for SSH access)
# Get it from: curl ifconfig.me
export HOME_IP="1.2.3.4/32"

# ==============================================================================
# MINECRAFT CONFIGURATION (Optional - can use defaults)
# ==============================================================================

export MINECRAFT_SERVER_NAME="atm10-server"
export MINECRAFT_MODPACK_VERSION="5.4"
export MINECRAFT_OCPU=4
export MINECRAFT_MEMORY_GB=24
export MINECRAFT_MIN_MEMORY="4G"
export MINECRAFT_MAX_MEMORY="20G"
export MINECRAFT_MOTD="ATM10 Server - Oracle Cloud Free Tier"
```

### Step 6.3: Get Your Public IP

You need your public IP for SSH access:

```bash
# Get your public IP
curl ifconfig.me

# Or
curl icanhazip.com

# Or
curl checkip.amazonaws.com
```

Add `/32` to the end for CIDR format: `1.2.3.4/32`

---

## 7. Test Credentials

Before deploying, verify your credentials work.

### Step 7.1: Install OCI CLI (Optional but Recommended)

**Linux/macOS:**
```bash
bash -c "$(curl -L https://raw.githubusercontent.com/oracle/oci-cli/master/scripts/install/install.sh)"
```

Follow the prompts (accept defaults).

**Or with Homebrew (macOS):**
```bash
brew install oci-cli
```

### Step 7.2: Configure OCI CLI

```bash
oci setup config
```

When prompted, enter:
- **Location for config**: `~/.oci/config` (default)
- **User OCID**: Your user OCID from Step 3.2
- **Tenancy OCID**: Your tenancy OCID from Step 3.1
- **Region**: Your region from Step 1.2 (e.g., `us-ashburn-1`)
- **Generate new RSA key pair**: `N` (we already have one)
- **Private key location**: `~/.oci/oci_api_key.pem`

### Step 7.3: Test OCI Connection

```bash
# Test namespace retrieval
oci os ns get

# Test compartment access
oci iam compartment list --compartment-id "$TF_VAR_compartment_id"

# Test instance listing (should be empty initially)
oci compute instance list --compartment-id "$TF_VAR_compartment_id"
```

**Expected Result**: Commands return JSON data without errors.

### Step 7.4: Test Terragrunt

```bash
# Load environment
cd terragrunt/oci/minecraft_server
source .env

# Verify variables are set
echo "Tenancy: $TF_VAR_tenancy_ocid"
echo "User: $TF_VAR_user_ocid"
echo "Region: $TF_VAR_region"
echo "Namespace: $OCI_NAMESPACE"
```

All should print your values (not empty).

---

## 8. Troubleshooting

### Issue: "NotAuthenticated" Error

**Error Message:**
```
Error: 401-NotAuthenticated
```

**Causes & Solutions:**

1. **Incorrect Fingerprint**
   - Verify fingerprint in OCI Console matches your `.env`
   - Go to: Profile → User Settings → API Keys
   - Delete and re-add the key if needed

2. **Wrong Private Key Path**
   - Verify file exists: `ls -la ~/.oci/oci_api_key.pem`
   - Check permissions: `chmod 600 ~/.oci/oci_api_key.pem`
   - Verify path in `.env` is correct

3. **Key Mismatch**
   - Ensure public key in OCI matches your private key
   - Regenerate if needed (Steps 2.1-2.2)

### Issue: "NotAuthorizedOrNotFound" Error

**Error Message:**
```
Error: 404-NotAuthorizedOrNotFound
```

**Causes & Solutions:**

1. **Wrong Compartment OCID**
   - Verify compartment exists in OCI Console
   - Check OCID is copied correctly
   - Ensure no extra spaces or characters

2. **Insufficient Permissions**
   - Your user might not have access to the compartment
   - Add user to Administrators group (for testing)
   - Go to: Identity → Users → Groups → Add User to Group

### Issue: "TenancyOCIDInvalid" Error

**Causes & Solutions:**

- Tenancy OCID must start with `ocid1.tenancy.oc1..`
- Copy from Profile → Tenancy (not from URL)
- Ensure no line breaks in the OCID

### Issue: "Can't find namespace"

**Solution:**
```bash
# Get namespace
oci os ns get

# Use the exact output in OCI_NAMESPACE
export OCI_NAMESPACE="<output-from-above>"
```

### Issue: "Region not found"

**Valid Regions for Always Free:**
- `us-ashburn-1` (US East)
- `us-phoenix-1` (US West)
- `eu-frankfurt-1` (Germany)
- `uk-london-1` (UK)

**Check your home region:**
1. OCI Console → Profile → Tenancy
2. Look for "Home Region"
3. Use the **Region Identifier** (not the display name)

### Issue: SSH Key Rejected

**Symptoms:**
- Can't SSH into instance after deployment
- "Permission denied (publickey)" error

**Solutions:**

1. **Verify key format:**
   ```bash
   # Should start with: ssh-rsa AAAAB3...
   cat ~/.ssh/minecraft_oci.pub
   ```

2. **Check for line breaks:**
   - Public key should be ONE line
   - No spaces or newlines in the middle

3. **Test key locally:**
   ```bash
   ssh-keygen -l -f ~/.ssh/minecraft_oci.pub
   ```
   Should show key length and fingerprint

### Issue: "Limit Exceeded" Error

**Error Message:**
```
Error: 400-LimitExceeded
```

**Causes:**
- Already using maximum Always Free resources
- Another ARM instance exists in your tenancy

**Solutions:**

1. **Check existing instances:**
   ```bash
   oci compute instance list --compartment-id "$TF_VAR_compartment_id" --all
   ```

2. **Check resource usage:**
   - OCI Console → Governance → Limits, Quotas and Usage
   - Look for "Compute" → "Standard.A1.Flex"
   - Ensure you have 4 OCPU and 24 GB available

3. **Delete old instances if needed:**
   - OCI Console → Compute → Instances
   - Terminate any unused instances

---

## Quick Reference Card

### Save This for Quick Access

```
# OCI Credentials Quick Reference
Tenancy OCID:    ocid1.tenancy.oc1..aaaaaaaXXXXX...
User OCID:       ocid1.user.oc1..aaaaaaaXXXXX...
Fingerprint:     aa:bb:cc:dd:ee:ff:00:11:22:33:44:55:66:77:88:99
Private Key:     ~/.oci/oci_api_key.pem
Compartment:     ocid1.compartment.oc1..aaaaaaaXXXXX...
Region:          us-ashburn-1
Namespace:       axzyourtenancy123
SSH Public Key:  ~/.ssh/minecraft_oci.pub
Public IP:       1.2.3.4/32
```

---

## Next Steps

After getting all credentials:

1. ✅ Fill in `.env` file
2. ✅ Source the environment: `source .env`
3. ✅ Test credentials: `oci os ns get`
4. ➡️ **Deploy network module**: `cd ../network && terragrunt apply`
5. ➡️ **Deploy Minecraft**: `cd ../minecraft_server && terragrunt apply`

See `README.md` for deployment instructions.

---

## Security Best Practices

1. **Never commit `.env` to git**
   - Already in `.gitignore`
   - Contains sensitive credentials

2. **Protect private keys**
   ```bash
   chmod 600 ~/.oci/oci_api_key.pem
   chmod 600 ~/.ssh/minecraft_oci
   ```

3. **Rotate API keys regularly**
   - Generate new keys every 90 days
   - Delete old keys from OCI Console

4. **Use compartments**
   - Isolate Minecraft resources
   - Easier to manage and delete

5. **Restrict IP access**
   - Use specific IP in `HOME_IP`, not `0.0.0.0/0`
   - Update when your IP changes

6. **Enable MFA**
   - OCI Console → Profile → User Settings → Enable MFA
   - Adds extra security layer

---

## Additional Resources

- **OCI Documentation**: https://docs.oracle.com/en-us/iaas/
- **OCI Free Tier**: https://www.oracle.com/cloud/free/
- **OCI CLI Setup**: https://docs.oracle.com/en-us/iaas/Content/API/SDKDocs/cliinstall.htm
- **API Keys Guide**: https://docs.oracle.com/en-us/iaas/Content/API/Concepts/apisigningkey.htm
- **Always Free Resources**: https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm

---

**Ready?** Once you have all credentials, head to `README.md` to deploy! 🚀