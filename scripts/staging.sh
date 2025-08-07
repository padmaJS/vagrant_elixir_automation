#!/bin/bash
# scripts/staging.sh - Staging environment specific setup

set -e

echo "=== Setting up Staging environment ==="

# Staging-specific packages (minimal, production-like)
apt-get install -y \
    logrotate \
    fail2ban \
    ufw

# Setup staging database with PostGIS (using template from common.sh)
echo "Creating staging database with PostGIS..."
sudo -u postgres createdb -T template_postgis vagrant_staging || echo "Staging database already exists"
sudo -u postgres psql -c "ALTER USER vagrant PASSWORD 'staging_password';" || true

# Verify PostGIS in staging database
if sudo -u postgres psql -d vagrant_staging -c "SELECT PostGIS_Version();" > /dev/null 2>&1; then
    echo "✅ Staging database ready with PostGIS"
else
    echo "❌ PostGIS not available in staging database"
fi

# Configure firewall (basic security)
ufw --force enable
ufw allow ssh
ufw allow 4000/tcp

# Setup staging-specific configuration
sudo -u vagrant bash -c '
    source /home/vagrant/.asdf/asdf.sh

    # Create a production-like project structure
    cd /home/vagrant
    if [ ! -d "app" ]; then
        mix phx.new app --no-install
        cd app
        mix deps.get

        # Configure for staging
        cat > config/staging.exs << "EOFCONFIG"
import Config

# Staging configuration
config :app, AppWeb.Endpoint,
  http: [port: 4000],
  url: [host: "192.168.56.20", port: 4000],
  cache_static_manifest: "priv/static/cache_manifest.json",
  server: true

# Database configuration
config :app, App.Repo,
  username: "vagrant",
  password: "staging_password",
  database: "vagrant_staging",
  hostname: "localhost",
  pool_size: 10

# Logging configuration
config :logger, level: :info

# Runtime configuration
import_config "runtime.exs"
EOFCONFIG

        # Setup database
        MIX_ENV=staging mix ecto.create
        MIX_ENV=staging mix ecto.migrate
    fi
'

# Setup staging environment variables
cat >> /home/vagrant/.bashrc << 'EOF'

# Staging environment variables
export MIX_ENV=staging
export DATABASE_URL="postgresql://vagrant:staging_password@localhost/vagrant_staging"
export SECRET_KEY_BASE=$(openssl rand -base64 64 | tr -d '\n')

# Staging aliases
alias deploy='MIX_ENV=staging mix release'
alias start-app='MIX_ENV=staging mix phx.server'
alias logs='journalctl -f -u app'

# Show current environment
echo "🚀 Staging Environment Ready!"
echo "Mix environment: $MIX_ENV"
echo "App location: ~/app"
echo "Database: PostgreSQL staging DB"
echo "Access via: http://192.168.56.20:4000"
echo ""
echo "This environment mimics production settings"
EOF

chown vagrant:vagrant /home/vagrant/.bashrc

echo "=== Staging environment setup completed ==="
