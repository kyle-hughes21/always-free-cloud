#cloud-config
package_update: true
package_upgrade: true

packages:
  - curl
  - wget
  - git
  - htop
  - nano
  - unzip
  - jq
  - docker.io
  - docker-compose
  - nix-bin

# Configure hostname
hostname: ${instance_name}

# Install and configure services
runcmd:
  # Update system
  - apt-get update && apt-get upgrade -y
  
  # Install Nix package manager
  - curl -L https://nixos.org/nix/install | sh -s -- --daemon
  - echo 'experimental-features = nix-command flakes' >> /etc/nix/nix.conf
  
  # Install Tailscale
  - curl -fsSL https://tailscale.com/install.sh | sh
  
  # Start Tailscale with auth key
  - tailscale up --authkey="${tailscale_auth_key}" --hostname="${instance_name}"
  
  # Enable and start Docker
  - systemctl enable docker
  - systemctl start docker
  - usermod -aG docker ubuntu
  
  # Mount data disk
  - mkdir -p /mnt/data
  - if [ -b /dev/disk/by-id/google-data-disk ]; then mount /dev/disk/by-id/google-data-disk /mnt/data; fi
  
  # Create directory for self-hosted apps
  - mkdir -p /opt/selfhosted
  - chown ubuntu:ubuntu /opt/selfhosted
  
  # Install k3s for lightweight Kubernetes
  - curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="--write-kubeconfig-mode=644" sh -
  - mkdir -p /home/ubuntu/.kube
  - cp /etc/rancher/k3s/k3s.yaml /home/ubuntu/.kube/config
  - chown ubuntu:ubuntu /home/ubuntu/.kube/config
  
  # Create docker network for services
  - docker network create web

users:
  - name: ubuntu
    groups: sudo, docker
    shell: /bin/bash
    sudo: ALL=(ALL) NOPASSWD:ALL
    ssh_authorized_keys:
      - ${ssh_public_key}

write_files:
  - path: /opt/selfhosted/docker-compose.yml
    content: |
      version: '3.8'
      services:
        traefik:
          image: traefik:v2.10
          container_name: traefik
          restart: unless-stopped
          ports:
            - "80:80"
            - "443:443"
            - "8080:8080"
          volumes:
            - /var/run/docker.sock:/var/run/docker.sock:ro
            - ./traefik:/etc/traefik
          networks:
            - web
          command:
            - --providers.docker=true
            - --providers.docker.exposedbydefault=false
            - --entrypoints.web.address=:80
            - --entrypoints.websecure.address=:443
            - --api.dashboard=true
            - --api.insecure=true
            
        portainer:
          image: portainer/portainer-ce:latest
          container_name: portainer
          restart: unless-stopped
          volumes:
            - /var/run/docker.sock:/var/run/docker.sock
            - portainer_data:/data
          networks:
            - web
          labels:
            - "traefik.enable=true"
            - "traefik.http.routers.portainer.rule=Host(`portainer.${instance_name}.ts.net`)"
            - "traefik.http.services.portainer.loadbalancer.server.port=9000"
            
        searxng:
          image: searxng/searxng:latest
          container_name: searxng
          restart: unless-stopped
          environment:
            - BASE_URL=http://${instance_name}.ts.net/search/
          volumes:
            - ./searxng:/etc/searxng
          networks:
            - web
          labels:
            - "traefik.enable=true"
            - "traefik.http.routers.searxng.rule=Host(`${instance_name}.ts.net`) && PathPrefix(`/search`)"
            - "traefik.http.services.searxng.loadbalancer.server.port=8080"
            
        vaultwarden:
          image: vaultwarden/server:latest
          container_name: vaultwarden
          restart: unless-stopped
          environment:
            - WEBSOCKET_ENABLED=true
            - SIGNUPS_ALLOWED=false
          volumes:
            - vaultwarden_data:/data
          networks:
            - web
          labels:
            - "traefik.enable=true"
            - "traefik.http.routers.vaultwarden.rule=Host(`vault.${instance_name}.ts.net`)"
            - "traefik.http.services.vaultwarden.loadbalancer.server.port=80"
            
      volumes:
        portainer_data:
        vaultwarden_data:
        
      networks:
        web:
          external: true
    owner: ubuntu:ubuntu
    permissions: '0644'
    
  - path: /opt/selfhosted/README.md
    content: |
      # GCP Self-Hosted Applications
      
      This instance is configured with:
      - Traefik reverse proxy
      - Portainer for container management
      - SearXNG for privacy-focused search
      - Vaultwarden for password management
      
      Access via Tailscale:
      - Traefik Dashboard: http://${instance_name}.ts.net:8080
      - Portainer: http://portainer.${instance_name}.ts.net
      - SearXNG: http://${instance_name}.ts.net/search
      - Vaultwarden: http://vault.${instance_name}.ts.net
      
      To start services:
      ```bash
      cd /opt/selfhosted
      docker-compose up -d
      ```
    owner: ubuntu:ubuntu
    permissions: '0644'
