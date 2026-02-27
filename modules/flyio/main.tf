# Fly.io Always-Free Infrastructure Module
# Free tier: 3 shared-cpu VMs with 256MB RAM each + 3GB persistent volumes + 160GB bandwidth/month

terraform {
  required_providers {
    fly = {
      source  = "fly-apps/fly"
      version = "~> 0.1"
    }
  }
}

# Create Fly.io application
resource "fly_app" "edge_nodes" {
  count = var.node_count
  name  = "${var.app_name}-${var.regions[count.index]}"
  org   = var.organization
}

# Configure VM resources (free tier: 256MB RAM, shared CPU)
resource "fly_machine" "edge_vm" {
  count  = var.node_count
  app    = fly_app.edge_nodes[count.index].name
  region = var.regions[count.index]
  name   = "${var.app_name}-${var.regions[count.index]}"

  services = [
    {
      ports = [
        {
          port     = 443
          handlers = ["tls", "http"]
        },
        {
          port     = 80
          handlers = ["http"]
        }
      ]
      protocol      = "tcp"
      internal_port = var.internal_port
    }
  ]

  image = var.docker_image

  env = merge(
    var.environment_variables,
    {
      FLY_REGION            = var.regions[count.index]
      TAILSCALE_AUTH_KEY    = var.tailscale_auth_key
      PRIMARY_BACKEND       = var.primary_backend_url
      REDIS_URL             = var.enable_redis ? fly_app.redis[0].hostname : ""
      POSTGRES_URL          = var.enable_postgres ? fly_app.postgres[0].hostname : ""
    }
  )

  cpus   = 1      # Shared CPU (free tier)
  memory = 256    # 256MB RAM (free tier)

  mounts = var.enable_persistent_storage ? [
    {
      volume      = fly_volume.persistent[count.index].id
      path        = var.mount_path
      size_gb     = var.volume_size_gb
    }
  ] : []
}

# Persistent volumes (free tier: 3GB total across all apps)
resource "fly_volume" "persistent" {
  count      = var.enable_persistent_storage ? var.node_count : 0
  app        = fly_app.edge_nodes[count.index].name
  name       = "${var.app_name}-vol-${var.regions[count.index]}"
  region     = var.regions[count.index]
  size       = var.volume_size_gb
  encrypted  = true
}

# Optional: Fly Postgres (separate from free tier, but affordable)
resource "fly_app" "postgres" {
  count = var.enable_postgres ? 1 : 0
  name  = "${var.app_name}-db"
  org   = var.organization
}

resource "fly_machine" "postgres" {
  count  = var.enable_postgres ? 1 : 0
  app    = fly_app.postgres[0].name
  region = var.primary_region
  name   = "${var.app_name}-postgres"

  image = "flyio/postgres:15"

  env = {
    POSTGRES_PASSWORD = var.postgres_password
  }

  cpus   = 1
  memory = 256

  mounts = [
    {
      volume  = fly_volume.postgres_data[0].id
      path    = "/var/lib/postgresql/data"
      size_gb = 1
    }
  ]
}

resource "fly_volume" "postgres_data" {
  count     = var.enable_postgres ? 1 : 0
  app       = fly_app.postgres[0].name
  name      = "${var.app_name}-postgres-data"
  region    = var.primary_region
  size      = 1
  encrypted = true
}

# Optional: Fly Redis (using Upstash free tier integration)
resource "fly_app" "redis" {
  count = var.enable_redis ? 1 : 0
  name  = "${var.app_name}-redis"
  org   = var.organization
}

# IP addresses for edge nodes
resource "fly_ip" "edge_ipv4" {
  count = var.allocate_ipv4 ? var.node_count : 0
  app   = fly_app.edge_nodes[count.index].name
  type  = "v4"
}

resource "fly_ip" "edge_ipv6" {
  count = var.node_count
  app   = fly_app.edge_nodes[count.index].name
  type  = "v6"
}
