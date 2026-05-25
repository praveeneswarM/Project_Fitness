#cloud-config
package_update: true
package_upgrade: true

write_files:
  - path: /opt/bootstrap/fitness.sh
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

      app_dir="/opt/apps/fitness-tracker"
      rm -rf "$app_dir"
      mkdir -p "$(dirname "$app_dir")"
      git clone "${github_repo}" "$app_dir"

      cd "$app_dir"
      npm install --omit=dev

      cat > .env <<EOF
      PORT=${app_port}
      MONGODB_URI=${mongodb_uri}
      EOF

      cat > /etc/nginx/sites-available/fitness-tracker.conf <<'EOF'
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
      ln -sf /etc/nginx/sites-available/fitness-tracker.conf /etc/nginx/sites-enabled/fitness-tracker.conf
      nginx -t
      systemctl restart nginx

      pm2 delete fitness-tracker || true
      pm2 start app.js --name fitness-tracker
      pm2 startup systemd -u root --hp /root
      pm2 save

runcmd:
  - [ bash, -lc, "/opt/bootstrap/fitness.sh" ]
