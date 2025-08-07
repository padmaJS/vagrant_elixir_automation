#!/bin/bash
# scripts/production.sh - Production environment specific setup

set -e

echo "=== Setting up Production environment ==="

# Production-specific security packages
apt-get install -y \
    logrotate \
    fail2ban \
    ufw \
    certbot \
    nginx-extras \
    monit

# Setup production database with PostGIS
sudo -u postgres createdb vagrant_production || true
sudo -u postgres psql -c "ALTER USER vagrant PASSWORD 'prod_secure_password_change_me';" || true

# Enable PostGIS extensions on production database
echo "Ensuring PostGIS extensions are installed on production database..."
sudo -u postgres psql -d vagrant_production -c "CREATE EXTENSION IF NOT EXISTS postgis;" 2>/dev/null || {
    echo "Retrying PostGIS installation..."
    sudo systemctl restart postgresql
    sleep 5
    sudo -u postgres psql -d vagrant_production -c "CREATE EXTENSION IF NOT EXISTS postgis;"
}

sudo -u postgres psql -d vagrant_production -c "CREATE EXTENSION IF NOT EXISTS postgis_topology;" 2>/dev/null || echo "PostGIS topology extension already exists or failed"
sudo -u postgres psql -d vagrant_production -c "CREATE EXTENSION IF NOT EXISTS fuzzystrmatch;" 2>/dev/null || echo "Fuzzystrmatch extension already exists or failed"

# Verify PostGIS is working
if sudo -u postgres psql -d vagrant_production -c "SELECT PostGIS_Version();" > /dev/null 2>&1; then
    POSTGIS_VERSION=$(sudo -u postgres psql -d vagrant_production -t -c "SELECT PostGIS_Version();" | xargs)
    echo "✅ PostGIS working on production DB! Version: $POSTGIS_VERSION"
else
    echo "❌ PostGIS installation verification failed on production database"
fi

# Configure strict firewall
ufw --force enable
ufw default deny incoming
ufw default allow outgoing
ufw allow ssh
ufw allow 80/tcp   # HTTP
ufw allow 443/tcp  # HTTPS
ufw allow 4000/tcp # Application port

# Configure fail2ban
systemctl enable fail2ban
systemctl start fail2ban

# Setup production-specific configuration
sudo -u vagrant bash -c '
    source /home/vagrant/.asdf/asdf.sh

    cd /home/vagrant
    if [ ! -d "production_app" ]; then
        mix phx.new production_app --no-install
        cd production_app
        mix deps.get

        # Configure for production
        cat > config/prod.secret.exs << "EOFCONFIG"
import Config

# Production database configuration
config :production_app, ProductionApp.Repo,
  username: "vagrant",
  password: "prod_secure_password_change_me",
  database: "vagrant_production",
  hostname: "localhost",
  pool_size: 15

# Production endpoint configuration
config :production_app, ProductionAppWeb.Endpoint,
  http: [port: 4000],
  url: [host: "192.168.56.40", port: 4000],
  cache_static_manifest: "priv/static/cache_manifest.json",
  server: true

# Runtime configuration
secret_key_base = System.get_env("SECRET_KEY_BASE") ||
  "CHANGE_ME_IN_PRODUCTION_TO_A_REAL_SECRET"

config :production_app, ProductionAppWeb.Endpoint,
  secret_key_base: secret_key_base

# SSL configuration (disabled for local development)
# config :production_app, ProductionAppWeb.Endpoint,
#   https: [
#     port: 443,
#     cipher_suite: :strong,
#     keyfile: System.get_env("SSL_KEY_PATH"),
#     certfile: System.get_env("SSL_CERT_PATH")
#   ]
EOFCONFIG

        # Setup production database
        MIX_ENV=prod mix ecto.create
        MIX_ENV=prod mix ecto.migrate

        # Compile assets
        MIX_ENV=prod mix assets.deploy
        MIX_ENV=prod mix compile
    fi
'

# Setup production environment variables
cat >> /home/vagrant/.bashrc << 'EOF'

# Production environment variables
export MIX_ENV=prod
export DATABASE_URL="postgresql://vagrant:prod_secure_password_change_me@localhost/vagrant_production"
export SECRET_KEY_BASE=$(openssl rand -base64 64 | tr -d '\n')

# Production aliases
alias prod-build='cd ~/production_app && MIX_ENV=prod mix release'
alias prod-start='cd ~/production_app && MIX_ENV=prod mix phx.server'
alias prod-console='cd ~/production_app && MIX_ENV=prod iex -S mix'
alias prod-migrate='cd ~/production_app && MIX_ENV=prod mix ecto.migrate'
alias check-security='sudo ufw status && sudo fail2ban-client status'

# Show current environment
echo "🏭 Production Environment Ready!"
echo "Mix environment: $MIX_ENV"
echo "App location: ~/production_app"
echo "Database: PostgreSQL production DB with PostGIS"
echo "Access via: http://192.168.56.40:4000"
echo "Security: UFW firewall + fail2ban enabled"
echo ""
echo "⚠️  This is a production-like environment"
echo "Remember to change default passwords in real production!"
EOF

chown vagrant:vagrant /home/vagrant/.bashrc

echo "=== Production environment setup completed ==="
