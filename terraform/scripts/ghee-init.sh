#cloud-config
package_update: true
package_upgrade: true

write_files:
  - path: /opt/bootstrap/ghee.sh
    permissions: "0755"
    owner: root:root
    content: |
      #!/usr/bin/env bash
      set -euo pipefail

      export DEBIAN_FRONTEND=noninteractive

      apt-get update -y
      apt-get install -y ca-certificates curl gnupg git nginx

      if ! command -v node >/dev/null 2>&1; then
        mkdir -p /etc/apt/keyrings
        curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg
        echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_20.x nodistro main" > /etc/apt/sources.list.d/nodesource.list
        apt-get update -y
        apt-get install -y nodejs
      fi

      npm install -g pm2

      app_dir="/opt/apps/organic-ghee"
      rm -rf "$app_dir"
      mkdir -p "$(dirname "$app_dir")"
      git clone "${github_repo}" "$app_dir"

      cd "$app_dir"
      npm install --omit=dev

      cat > /etc/nginx/sites-available/organic-ghee.conf <<'EOF'
      server {
        listen 80 default_server;
        listen [::]:80 default_server;

        location / {
          proxy_pass http://127.0.0.1:${app_port};
          proxy_http_version 1.1;
          proxy_set_header Upgrade $http_upgrade;
          proxy_set_header Connection 'upgrade';
          proxy_set_header Host $host;
          proxy_cache_bypass $http_upgrade;
        }
      }
      EOF

      rm -f /etc/nginx/sites-enabled/default
      ln -sf /etc/nginx/sites-available/organic-ghee.conf /etc/nginx/sites-enabled/organic-ghee.conf
      nginx -t
      systemctl restart nginx

      pm2 delete organic-ghee || true
      pm2 start "node src/app.js" --name organic-ghee
      pm2 startup systemd -u root --hp /root
      pm2 save

runcmd:
  - [ bash, -lc, "/opt/bootstrap/ghee.sh" ]
