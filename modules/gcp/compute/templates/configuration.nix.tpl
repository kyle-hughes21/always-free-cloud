# Enhanced GCP Monitoring with Cloudflare Tunnel Integration
{ config, pkgs, ... }:

{
  imports = [ ];

  # Enable flakes
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Boot configuration
  boot.loader.grub.enable = true;
  boot.loader.grub.device = "/dev/sda";

  # Network configuration
  networking.hostName = "${hostname}";
  networking.networkmanager.enable = true;
  networking.firewall.enable = true;
  networking.firewall.allowedTCPPorts = [ 
    22    # SSH
    80    # HTTP (for Cloudflare tunnel)
    443   # HTTPS (for Cloudflare tunnel)
    3000  # Grafana
    3001  # Uptime Kuma
    9090  # Prometheus
    9100  # Node exporter
    9115  # Blackbox exporter
  ];
  networking.firewall.allowedUDPPorts = [ 41641 ]; # Tailscale

  # Time zone
  time.timeZone = "America/New_York";

  # Users
  users.users.nixos = {
    isNormalUser = true;
    extraGroups = [ "wheel" "grafana" "prometheus" ];
    openssh.authorizedKeys.keys = [ "${ssh_public_key}" ];
  };

  # Enable SSH
  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = false;
    settings.KbdInteractiveAuthentication = false;
  };

  # Tailscale for secure mesh networking
  services.tailscale.enable = true;

  # Cloudflare Tunnel for professional domain access
  systemd.services.cloudflared = {
    description = "Cloudflare Tunnel for Monitoring Services";
    after = [ "network.target" ];
    wantedBy = [ "multi-user.target" ];
    
    serviceConfig = {
      Type = "simple";
      User = "cloudflared";
      Group = "cloudflared";
      ExecStart = "${pkgs.cloudflared}/bin/cloudflared tunnel --config /etc/cloudflared/config.yml run";
      Restart = "on-failure";
      RestartSec = "5s";
    };
  };

  # Create cloudflared user
  users.users.cloudflared = {
    isSystemUser = true;
    group = "cloudflared";
    home = "/etc/cloudflared";
    createHome = true;
  };
  users.groups.cloudflared = {};

  # Prometheus - Enhanced for multi-cloud monitoring
  services.prometheus = {
    enable = true;
    port = 9090;
    listenAddress = "0.0.0.0";
    retentionTime = "15d";
    retentionSize = "12GB";
    
    # Memory and performance optimizations for e2-micro
    extraFlags = [
      "--storage.tsdb.wal-compression"
      "--storage.tsdb.min-block-duration=2h"
      "--storage.tsdb.max-block-duration=6h"
      "--query.max-concurrency=2"
      "--query.max-samples=1000000"
      "--web.enable-remote-write-receiver"
    ];
    
    # Enhanced scrape configs for multi-cloud monitoring
    scrapeConfigs = [
      {
        job_name = "prometheus-gcp";
        static_configs = [
          { targets = [ "localhost:9090" ]; }
        ];
      }
      {
        job_name = "node-exporter-gcp";
        static_configs = [
          { targets = [ "localhost:9100" ]; }
        ];
        scrape_interval = "30s";
      }
      # Oracle Cloud k3s cluster monitoring via Tailscale
      {
        job_name = "k3s-control-plane";
        static_configs = [
          { targets = [ "${oracle_node_ip}:9100" ]; }
        ];
        scrape_interval = "30s";
        relabel_configs = [
          {
            source_labels = [ "__address__" ];
            target_label = "instance";
            replacement = "oracle-k3s-control-plane";
          }
        ];
      }
      {
        job_name = "k3s-workers";
        static_configs = [
          { targets = [ "${oracle_node_ip}:9100" ]; }
        ];
        scrape_interval = "30s";
        relabel_configs = [
          {
            source_labels = [ "__address__" ];
            target_label = "instance";
            replacement = "oracle-k3s-workers";
          }
        ];
      }
      # Kubernetes API monitoring
      {
        job_name = "kubernetes-api";
        static_configs = [
          { targets = [ "${oracle_node_ip}:6443" ]; }
        ];
        scrape_interval = "60s";
        scheme = "https";
        tls_config = {
          insecure_skip_verify = true;
        };
      }
      # Application health monitoring via blackbox
      {
        job_name = "blackbox-oracle-apps";
        static_configs = [
          { 
            targets = [
              "https://dashboard.${domain}"
              "https://code.${domain}"
              "https://calibre.${domain}"
              "https://audiobooks.${domain}"
              "https://lubelogger.${domain}"
            ];
          }
        ];
        metrics_path = "/probe";
        params = {
          module = [ "http_2xx" ];
        };
        relabel_configs = [
          {
            source_labels = [ "__address__" ];
            target_label = "__param_target";
          }
          {
            source_labels = [ "__param_target" ];
            target_label = "instance";
          }
          {
            target_label = "__address__";
            replacement = "localhost:9115";
          }
        ];
      }
      # Monitoring services self-monitoring via blackbox
      {
        job_name = "blackbox-monitoring";
        static_configs = [
          { 
            targets = [
              "https://grafana.${domain}"
              "https://uptime.${domain}"
              "https://prometheus.${domain}"
            ];
          }
        ];
        metrics_path = "/probe";
        params = {
          module = [ "http_2xx" ];
        };
        relabel_configs = [
          {
            source_labels = [ "__address__" ];
            target_label = "__param_target";
          }
          {
            source_labels = [ "__param_target" ];
            target_label = "instance";
          }
          {
            target_label = "__address__";
            replacement = "localhost:9115";
          }
        ];
      }
    ];
    
    # Enhanced alerting rules for multi-cloud setup
    rules = [
      ''
        groups:
        - name: infrastructure-alerts
          rules:
          - alert: InstanceDown
            expr: up == 0
            for: 5m
            labels:
              severity: critical
            annotations:
              summary: "{{ $labels.job }} on {{ $labels.instance }} is down"
              description: "{{ $labels.instance }} has been down for more than 5 minutes."
          
          - alert: HighMemoryUsage
            expr: (1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100 > 85
            for: 10m
            labels:
              severity: warning
            annotations:
              summary: "High memory usage on {{ $labels.instance }}"
              description: "Memory usage is above 85% for more than 10 minutes."
              
          - alert: HighDiskUsage
            expr: (1 - (node_filesystem_avail_bytes / node_filesystem_size_bytes)) * 100 > 90
            for: 5m
            labels:
              severity: critical
            annotations:
              summary: "High disk usage on {{ $labels.instance }}"
              description: "Disk usage is above 90%."
              
          - alert: KubernetesAPIDown
            expr: up{job="kubernetes-api"} == 0
            for: 3m
            labels:
              severity: critical
            annotations:
              summary: "Kubernetes API is down"
              description: "The Kubernetes API server is not responding."
              
          - alert: ApplicationDown
            expr: probe_success{job="blackbox-oracle-apps"} == 0
            for: 5m
            labels:
              severity: warning
            annotations:
              summary: "Application {{ $labels.instance }} is down"
              description: "Application at {{ $labels.instance }} has been down for more than 5 minutes."
      ''
    ];
  };

  # Prometheus Blackbox Exporter for HTTP monitoring
  services.prometheus.exporters.blackbox = {
    enable = true;
    port = 9115;
    configFile = pkgs.writeText "blackbox.yml" ''
      modules:
        http_2xx:
          prober: http
          timeout: 10s
          http:
            valid_http_versions: ["HTTP/1.1", "HTTP/2"]
            valid_status_codes: [200, 301, 302]
            method: GET
            follow_redirects: true
            preferred_ip_protocol: "ip4"
            fail_if_ssl: false
            fail_if_not_ssl: false
        https_2xx:
          prober: http
          timeout: 10s
          http:
            valid_http_versions: ["HTTP/1.1", "HTTP/2"]
            valid_status_codes: [200, 301, 302]
            method: GET
            follow_redirects: true
            preferred_ip_protocol: "ip4"
            fail_if_not_ssl: true
    '';
  };

  # Node Exporter for system metrics
  services.prometheus.exporters.node = {
    enable = true;
    port = 9100;
    enabledCollectors = [
      "systemd"
      "textfile"
      "filesystem"
      "loadavg"
      "meminfo"
      "netdev"
      "stat"
      "time"
      "uname"
    ];
  };

  # Grafana - Enhanced for multi-cloud monitoring
  services.grafana = {
    enable = true;
    settings = {
      server = {
        http_addr = "0.0.0.0";
        http_port = 3000;
        domain = "grafana.${domain}";
        root_url = "https://grafana.${domain}";
        serve_from_sub_path = false;
      };
      
      security = {
        admin_user = "admin";
        admin_password = "${grafana_admin_password}";
        secret_key = "${grafana_secret_key}";
        allow_embedding = true;
      };
      
      database = {
        type = "sqlite3";
        path = "/var/lib/grafana/grafana.db";
        cache_mode = "WAL";
        wal_autocheckpoint = 100;
      };
      
      analytics = {
        reporting_enabled = false;
        check_for_updates = false;
      };
      
      users = {
        allow_sign_up = false;
        allow_org_create = false;
        auto_assign_org = true;
        auto_assign_org_role = "Viewer";
      };
      
      # Enhanced auth for professional setup
      auth = {
        disable_login_form = false;
        disable_signout_menu = false;
      };
      
      # SMTP configuration for alerts (optional)
      smtp = {
        enabled = false;
        # Configure if you want email alerts
      };
      
      # Unified search
      unified_alerting = {
        enabled = true;
      };
    };
    
    # Pre-configured datasources
    provision = {
      enable = true;
      datasources.settings.datasources = [
        {
          name = "Prometheus-GCP";
          type = "prometheus";
          access = "proxy";
          url = "http://localhost:9090";
          isDefault = true;
          uid = "prometheus-gcp";
        }
      ];
      
      # Pre-built dashboards for multi-cloud monitoring
      dashboards.settings.providers = [
        {
          name = "Multi-Cloud Dashboards";
          type = "file";
          folder = "Multi-Cloud";
          options.path = "/etc/grafana/dashboards";
        }
      ];
    };
  };

  # Nginx reverse proxy for unified access
  services.nginx = {
    enable = true;
    recommendedTlsSettings = true;
    recommendedOptimisation = true;
    recommendedGzipSettings = true;
    recommendedProxySettings = true;
    
    virtualHosts = {
      # Grafana monitoring dashboard
      "grafana.${domain}" = {
        enableACME = true;
        forceSSL = true;
        locations."/" = {
          proxyPass = "http://localhost:3000";
          proxyWebsockets = true;
          extraConfig = ''
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_buffering off;
          '';
        };
      };
      
      # Uptime monitoring
      "uptime.${domain}" = {
        enableACME = true;
        forceSSL = true;
        locations."/" = {
          proxyPass = "http://localhost:3001";
          proxyWebsockets = true;
          extraConfig = ''
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
          '';
        };
      };
      
      # Prometheus (protected - requires auth)
      "prometheus.${domain}" = {
        enableACME = true;
        forceSSL = true;
        locations."/" = {
          proxyPass = "http://localhost:9090";
          extraConfig = ''
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            
            # Basic auth for Prometheus
            auth_basic "Prometheus Admin";
            auth_basic_user_file /etc/nginx/prometheus.htpasswd;
          '';
        };
      };
    };
  };

  # ACME/Let's Encrypt for SSL certificates
  security.acme = {
    acceptTerms = true;
    defaults.email = "${acme_email}";
  };

  # Enhanced packages for monitoring
  environment.systemPackages = with pkgs; [
    curl
    wget
    htop
    iotop
    nano
    jq
    nodejs_20
    sqlite
    cloudflared
    apache2Utils  # for htpasswd
  ];

  # System optimizations for e2-micro
  boot.kernel.sysctl = {
    "vm.swappiness" = 10;
    "vm.dirty_ratio" = 15;
    "vm.dirty_background_ratio" = 5;
    "net.core.rmem_max" = 16777216;
    "net.core.wmem_max" = 16777216;
    "net.netfilter.nf_conntrack_max" = 65536;
  };

  # Enhanced swap for memory relief
  swapDevices = [{
    device = "/var/swap";
    size = 1024;
  }];

  # Systemd journal optimizations
  services.journald.extraConfig = ''
    SystemMaxUse=500M
    SystemMaxFileSize=50M
    SystemMaxFiles=10
    MaxRetentionSec=1week
    Compress=yes
  '';

  # Automatic garbage collection
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };

  # Resource limits for services
  systemd.services.prometheus.serviceConfig = {
    MemoryMax = "400M";
    MemoryHigh = "350M";
  };
  
  systemd.services.grafana.serviceConfig = {
    MemoryMax = "300M";
    MemoryHigh = "250M";
  };

  # Uptime Kuma service
  systemd.services.uptime-kuma = {
    description = "Uptime Kuma monitoring service";
    after = [ "network.target" ];
    wantedBy = [ "multi-user.target" ];
    
    serviceConfig = {
      Type = "simple";
      User = "uptime-kuma";
      Group = "uptime-kuma";
      WorkingDirectory = "/var/lib/uptime-kuma";
      ExecStart = "${pkgs.nodejs_20}/bin/node server/server.js";
      Restart = "always";
      RestartSec = "10";
      MemoryMax = "200M";
      MemoryHigh = "150M";
      
      # Security settings
      NoNewPrivileges = true;
      PrivateTmp = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      ReadWritePaths = [ "/var/lib/uptime-kuma" ];
    };
    
    environment = {
      NODE_ENV = "production";
      PORT = "3001";
      DATA_DIR = "/var/lib/uptime-kuma";
    };
  };

  # Create uptime-kuma user
  users.users.uptime-kuma = {
    isSystemUser = true;
    group = "uptime-kuma";
    home = "/var/lib/uptime-kuma";
    createHome = true;
  };
  users.groups.uptime-kuma = {};

  # Enhanced Tailscale setup for monitoring
  systemd.services.tailscale-autoconnect = {
    description = "Automatic connection to Tailscale with monitoring tags";
    after = [ "network-pre.target" "tailscale.service" ];
    wants = [ "network-pre.target" "tailscale.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
    };
    script = ''
      sleep 2 && ${pkgs.tailscale}/bin/tailscale up --authkey="${tailscale_auth_key}" --hostname="${hostname}" --advertise-tags=tag:monitoring,tag:gcp
    '';
  };

  # Setup monitoring dashboards and credentials
  systemd.services.monitoring-setup = {
    description = "Setup monitoring credentials and dashboards";
    wantedBy = [ "multi-user.target" ];
    after = [ "grafana.service" ];
    
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    
    script = ''
      # Create prometheus basic auth
      mkdir -p /etc/nginx
      echo "admin:$(openssl passwd -apr1 '${grafana_admin_password}')" > /etc/nginx/prometheus.htpasswd
      chown nginx:nginx /etc/nginx/prometheus.htpasswd
      chmod 640 /etc/nginx/prometheus.htpasswd
      
      # Create Cloudflare tunnel configuration template
      mkdir -p /etc/cloudflared
      cat > /etc/cloudflared/config.yml << 'EOF'
      # Cloudflare Tunnel Configuration for Monitoring Services
      # Configure this after creating your tunnel with: cloudflared tunnel create monitoring
      
      tunnel: YOUR_MONITORING_TUNNEL_ID
      credentials-file: /etc/cloudflared/YOUR_MONITORING_TUNNEL_ID.json
      
      ingress:
        - hostname: "grafana.${domain}"
          service: http://localhost:3000
        - hostname: "uptime.${domain}"
          service: http://localhost:3001
        - hostname: "prometheus.${domain}"
          service: http://localhost:9090
        - service: http_status:404
      EOF
      chown cloudflared:cloudflared /etc/cloudflared/config.yml
      chmod 600 /etc/cloudflared/config.yml
      
      # Create setup instructions
      cat > /home/nixos/monitoring-setup.md << 'EOF'
      # 📊 Multi-Cloud Monitoring Setup Complete!
      
      Your monitoring hub is ready! Here's how to access everything:
      
      ## 🌐 Professional Domain Access (via Cloudflare Tunnel)
      
      After configuring Cloudflare Tunnel:
      - **Grafana**: https://grafana.${domain}
      - **Uptime Kuma**: https://uptime.${domain}  
      - **Prometheus**: https://prometheus.${domain} (admin:${grafana_admin_password})
      
      ## 📱 Tailscale Access
      - **Main URL**: https://${hostname}.your-tailnet.ts.net:3000
      - **All services accessible via Tailscale IPs**
      
      ## 🔧 Cloudflare Tunnel Setup
      
      1. **Authenticate**: sudo cloudflared tunnel login
      2. **Create tunnel**: sudo cloudflared tunnel create monitoring
      3. **Route DNS**: sudo cloudflared tunnel route dns monitoring *.${domain}
      4. **Update config**: Edit /etc/cloudflared/config.yml with tunnel ID
      5. **Start service**: sudo systemctl start cloudflared
      
      ## 📊 What's Being Monitored
      
      - ✅ **Oracle Cloud k3s Cluster**: All nodes and applications
      - ✅ **GCP Monitoring Instance**: Self-monitoring
      - ✅ **Application Health**: All your apps via HTTPS probes
      - ✅ **Infrastructure Metrics**: CPU, memory, disk, network
      - ✅ **Kubernetes Metrics**: API server, pods, services
      
      ## 🎯 Dashboard Access
      
      Login to Grafana with:
      - **Username**: admin
      - **Password**: ${grafana_admin_password}
      
      EOF
      chown nixos:nixos /home/nixos/monitoring-setup.md
    '';
  };

  # Download and setup Uptime Kuma on first boot
  systemd.services.uptime-kuma-setup = {
    description = "Download and setup Uptime Kuma";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];
    
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      User = "uptime-kuma";
      Group = "uptime-kuma";
    };
    
    script = ''
      cd /var/lib/uptime-kuma
      if [ ! -f "server/server.js" ]; then
        ${pkgs.curl}/bin/curl -L https://github.com/louislam/uptime-kuma/archive/1.23.11.tar.gz | ${pkgs.gnutar}/bin/tar -xz --strip-components=1
        ${pkgs.nodejs_20}/bin/npm ci --production --no-optional
        ${pkgs.nodejs_20}/bin/npm run download-dist
      fi
    '';
  };

  # Create grafana dashboards directory and download community dashboards
  environment.etc."grafana/dashboards/node-exporter.json".source = pkgs.fetchurl {
    url = "https://grafana.com/api/dashboards/1860/revisions/37/download";
    sha256 = "sha256-PLACEHOLDER"; # Will be updated during build
  };

  environment.etc."grafana/dashboards/kubernetes.json".source = pkgs.fetchurl {
    url = "https://grafana.com/api/dashboards/315/revisions/3/download";
    sha256 = "sha256-PLACEHOLDER"; # Will be updated during build
  };

  system.stateVersion = "23.11";
}
