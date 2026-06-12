# CouchDB for Obsidian Livesync

Single-node CouchDB on the OCI K3s cluster, fronted by Cloudflare Tunnel.
Used by the [obsidian-livesync](https://github.com/vrtmrz/obsidian-livesync)
plugin to replicate notes across devices with end-to-end encryption.

## Deploy

```bash
cd modules/oci/charts/helm-charts
helmfile -l name=couchdb apply
```

## Retrieve admin credentials

`createAdminSecret: true` generates a random password on first install.

```bash
kubectl -n databases get secret couchdb-couchdb \
  -o jsonpath='{.data.adminPassword}' | base64 -d ; echo
# Username is `admin` (per values.yaml).
```

Save these in Bitwarden — the secret is regenerated on every fresh install.

## Add the Cloudflare Tunnel route

The endpoint `couchdb.hugheshome.org` is already in the helmfile's
`global.cloudflare.tunnel.endpoints` list. Add the corresponding route to
your Cloudflare tunnel config so it points at the in-cluster Service:

| Hostname                  | Service                                                        |
|---------------------------|----------------------------------------------------------------|
| `couchdb.hugheshome.org`  | `http://couchdb-svc-couchdb.databases.svc.cluster.local:5984`  |

If you manage the tunnel via `scripts/setup-cloudflare-tunnels.sh`, add an
`ingress` entry mapping that hostname to that service URL and re-run the
script.

## Verify

```bash
# From inside the cluster — should return {"couchdb":"Welcome", ...}
kubectl -n databases run -it --rm curl --image=curlimages/curl --restart=Never -- \
  curl -sf http://couchdb-svc-couchdb:5984/

# From outside — should hit auth and return 401 (since require_valid_user=true)
curl -i https://couchdb.hugheshome.org/
```

## Create the Livesync database

Create a dedicated database for the vault. Pick any name — it goes in the
plugin config too.

```bash
ADMIN_PASS=$(kubectl -n databases get secret couchdb-couchdb \
  -o jsonpath='{.data.adminPassword}' | base64 -d)

curl -X PUT https://admin:"$ADMIN_PASS"@couchdb.hugheshome.org/obsidian-livesync
```

## Obsidian Livesync plugin settings

Install the **Self-hosted LiveSync** community plugin in Obsidian, then
under **Remote Database configuration**:

| Field                  | Value                                                      |
|------------------------|------------------------------------------------------------|
| URI                    | `https://couchdb.hugheshome.org`                           |
| Username               | `admin`                                                    |
| Password               | (the password retrieved above)                             |
| Database name          | `obsidian-livesync`                                        |
| End-to-end encryption  | **Enable** — pick a strong passphrase, store in Bitwarden  |
| Path obfuscation       | Enable (recommended)                                       |

Use **Test Database Connection** before initial setup. Once green, run
**Initialize database with the contents of this device** on your most
authoritative device (probably desktop). On every other device, install
the plugin, enter the same URI / credentials / E2EE passphrase, and run
**Replicate now** — do **not** initialize from any other device or you'll
overwrite the canonical copy.

## Storage

PVC `database-storage-couchdb-couchdb-0` on `oci-bv`, 10 GiB. Bump
`persistentVolume.size` in `couchdb.yaml` and `kubectl edit pvc` (OCI
block volumes support online expansion) if you outgrow it. Note CouchDB
keeps full revision history — schedule a periodic compaction job if
storage growth gets worrying:

```bash
curl -X POST -H 'Content-Type: application/json' \
  https://admin:"$ADMIN_PASS"@couchdb.hugheshome.org/obsidian-livesync/_compact
```
