#!/bin/bash
# scripts/development.sh - Development environment specific setup

set -e

echo "=== Setting up Development environment ==="

# Development-specific packages
apt-get install -y \
    vim \
    htop \
    tree \
    jq \
    httpie \
    postgresql-client

# Setup development database (PostGIS already available from common.sh)
sudo -u postgres createdb vagrant_dev || echo "Database already exists"
sudo -u postgres psql -c "ALTER USER vagrant PASSWORD 'password';" || true

# Create development database with PostGIS using template
echo "Creating development database with PostGIS template..."
sudo -u postgres dropdb vagrant_dev || true
sudo -u postgres createdb -T template_postgis vagrant_dev

# Verify PostGIS is working in development database
if sudo -u postgres psql -d vagrant_dev -c "SELECT PostGIS_Version();" > /dev/null 2>&1; then
    POSTGIS_VERSION=$(sudo -u postgres psql -d vagrant_dev -t -c "SELECT PostGIS_Version();" | xargs)
    echo "✅ Development database ready with PostGIS: $POSTGIS_VERSION"
else
    echo "❌ PostGIS not available in development database"
fi

# Install development tools
sudo -u vagrant bash -c '
    source /home/vagrant/.asdf/asdf.sh

    # Install useful development mix tasks
    mix archive.install hex ex_doc --force
    mix archive.install hex credo --force

    # Create a sample Phoenix project
    cd /home/vagrant
    if [ ! -d "sample_app" ]; then
        mix phx.new sample_app --no-install
        cd sample_app
        mix deps.get

        # Configure database
        sed -i "s/username: \"postgres\"/username: \"vagrant\"/" config/dev.exs
        sed -i "s/password: \"postgres\"/password: \"password\"/" config/dev.exs
        sed -i "s/hostname: \"localhost\"/hostname: \"localhost\"/" config/dev.exs

        # Setup database
        mix ecto.create
        mix ecto.migrate
    fi
'

# Setup development conveniences
cat >> /home/vagrant/.bashrc << 'EOF'

# Development environment variables
export MIX_ENV=dev
export DATABASE_URL="postgresql://vagrant:password@localhost/vagrant_dev"

# Development aliases
alias ll='ls -la'
alias la='ls -A'
alias l='ls -CF'
alias ..='cd ..'
alias ...='cd ../..'
alias grep='grep --color=auto'
alias iex='iex -S mix'
alias server='mix phx.server'

# PostGIS specific aliases
alias pgis-version='psql -d vagrant_dev -c "SELECT PostGIS_Version();"'
alias pgis-test='psql -d vagrant_dev -c "SELECT ST_GeomFromText('\''POINT(-71.060316 48.432044)'\'', 4326);"'
alias connect-db='psql -h localhost -U vagrant -d vagrant_dev'

# Show current environment
echo "🔧 Development Environment Ready!"
echo "Mix environment: $MIX_ENV"
echo "Sample app location: ~/sample_app"
echo "Database: PostgreSQL with PostGIS on localhost:5432"
echo "Redis: Running on localhost:6379"
echo ""
echo "Useful commands:"
echo "  mix phx.server     - Start Phoenix server"
echo "  iex -S mix         - Start interactive Elixir with project loaded"
echo "  mix test           - Run tests"
echo "  connect-db         - Connect to PostgreSQL database"
echo "  pgis-version       - Check PostGIS version"
echo "  pgis-test          - Test PostGIS with sample geometry"
EOF

chown vagrant:vagrant /home/vagrant/.bashrc

echo "=== Development environment setup completed ==="
