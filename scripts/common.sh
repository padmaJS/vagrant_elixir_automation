#!/bin/bash
# scripts/common.sh - Common setup for all environments

set -e

echo "=== Setting up common environment ==="

# Update system
apt-get update
apt-get upgrade -y

# Install essential packages
apt-get install -y \
    curl \
    wget \
    git \
    build-essential \
    autoconf \
    m4 \
    libncurses5-dev \
    libwxgtk3.0-gtk3-dev \
    libgl1-mesa-dev \
    libglu1-mesa-dev \
    libpng-dev \
    libssh-dev \
    unixodbc-dev \
    xsltproc \
    fop \
    libxml2-utils \
    libncurses-dev \
    openjdk-11-jdk \
    postgresql \
    postgresql-contrib \
    postgresql-client \
    redis-server \
    nginx

# Install PostGIS (detect PostgreSQL version dynamically)
PG_VERSION=$(sudo -u postgres psql -t -c "SELECT version();" | grep -oP '\d+\.\d+' | head -1 | cut -d'.' -f1)
echo "Detected PostgreSQL version: $PG_VERSION"

apt-get install -y \
    postgis \
    postgresql-$PG_VERSION-postgis-3 \
    postgresql-$PG_VERSION-postgis-3-scripts \
    postgresql-postgis \
    postgresql-postgis-scripts

# Install Node.js (needed for Phoenix assets)
curl -fsSL https://deb.nodesource.com/setup_18.x | bash -
apt-get install -y nodejs

# Install asdf version manager
if [ ! -d "/home/vagrant/.asdf" ]; then
    sudo -u vagrant git clone https://github.com/asdf-vm/asdf.git /home/vagrant/.asdf --branch v0.13.1
    echo '. "$HOME/.asdf/asdf.sh"' >> /home/vagrant/.bashrc
    echo '. "$HOME/.asdf/completions/asdf.bash"' >> /home/vagrant/.bashrc
fi

# Install Erlang and Elixir via asdf
sudo -u vagrant bash -c '
    source /home/vagrant/.asdf/asdf.sh
    asdf plugin add erlang
    asdf plugin add elixir
    asdf install erlang 26.1.2
    asdf install elixir 1.15.7-otp-26
    asdf global erlang 26.1.2
    asdf global elixir 1.15.7-otp-26
'

# Setup PostgreSQL with PostGIS
systemctl start postgresql
systemctl enable postgresql

# Wait for PostgreSQL to be fully ready
sleep 5

# Create user and database
sudo -u postgres createuser -s vagrant || true
sudo -u vagrant createdb vagrant_dev || true

# Wait a bit more and restart PostgreSQL to ensure PostGIS packages are loaded
systemctl restart postgresql
sleep 3

# Enable PostGIS extension on the default database
echo "Installing PostGIS extensions on vagrant_dev..."
sudo -u postgres psql -d vagrant_dev -c "CREATE EXTENSION IF NOT EXISTS postgis;" || echo "PostGIS extension installation failed - will retry"
sudo -u postgres psql -d vagrant_dev -c "CREATE EXTENSION IF NOT EXISTS postgis_topology;" || echo "PostGIS topology extension failed"
sudo -u postgres psql -d vagrant_dev -c "CREATE EXTENSION IF NOT EXISTS fuzzystrmatch;" || echo "Fuzzystrmatch extension failed"
sudo -u postgres psql -d vagrant_dev -c "CREATE EXTENSION IF NOT EXISTS postgis_tiger_geocoder;" || echo "Tiger geocoder extension failed"

# Verify PostGIS installation
if sudo -u postgres psql -d vagrant_dev -c "SELECT PostGIS_Version();" > /dev/null 2>&1; then
    POSTGIS_VERSION=$(sudo -u postgres psql -d vagrant_dev -t -c "SELECT PostGIS_Version();" | xargs)
    echo "✅ PostGIS working on vagrant_dev! Version: $POSTGIS_VERSION"
else
    echo "❌ PostGIS installation needs troubleshooting"
fi

# Create a template database with PostGIS for easy database creation
echo "Creating PostGIS template database..."
sudo -u postgres createdb template_postgis || echo "Template database already exists"
sudo -u postgres psql -d template_postgis -c "CREATE EXTENSION IF NOT EXISTS postgis;" || echo "PostGIS already in template"
sudo -u postgres psql -d template_postgis -c "CREATE EXTENSION IF NOT EXISTS postgis_topology;" || echo "Topology already in template"
sudo -u postgres psql -d template_postgis -c "CREATE EXTENSION IF NOT EXISTS fuzzystrmatch;" || echo "Fuzzystrmatch already in template"
sudo -u postgres psql -d template_postgis -c "CREATE EXTENSION IF NOT EXISTS postgis_tiger_geocoder;" || echo "Geocoder already in template"

echo "✅ PostGIS template database created - new databases can use: createdb -T template_postgis mydb"

# Setup Redis
systemctl start redis-server
systemctl enable redis-server

# Install Phoenix framework
sudo -u vagrant bash -c '
    source /home/vagrant/.asdf/asdf.sh
    mix local.hex --force
    mix local.rebar --force
    mix archive.install hex phx_new --force
'

echo "=== Common setup completed ==="
