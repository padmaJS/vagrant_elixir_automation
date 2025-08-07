#!/bin/bash
# scripts/sandbox.sh - Sandbox environment specific setup

set -e

echo "=== Setting up Sandbox environment ==="

# Install extra tools for experimentation
apt-get install -y \
    vim \
    nano \
    emacs \
    htop \
    tree \
    curl \
    wget \
    jq \
    httpie \
    sqlite3 \
    mysql-server \
    docker.io \
    docker-compose

# Setup sandbox databases with PostGIS (using template from common.sh)
echo "Creating sandbox databases with PostGIS..."
sudo -u postgres createdb -T template_postgis vagrant_sandbox || echo "Sandbox database already exists"
sudo -u postgres createdb -T template_postgis experimental_db || echo "Experimental database already exists"
sudo -u postgres psql -c "ALTER USER vagrant PASSWORD 'sandbox123';" || true

# Verify PostGIS in sandbox databases
for db in vagrant_sandbox experimental_db; do
    if sudo -u postgres psql -d $db -c "SELECT PostGIS_Version();" > /dev/null 2>&1; then
        echo "✅ Database $db ready with PostGIS"
    else
        echo "❌ PostGIS not available in database $db"
    fi
done

# Add vagrant to docker group
usermod -aG docker vagrant

# Setup multiple Elixir projects for experimentation
sudo -u vagrant bash -c '
    source /home/vagrant/.asdf/asdf.sh

    cd /home/vagrant

    # Create different types of projects

    # 1. Basic Elixir project
    if [ ! -d "basic_elixir" ]; then
        mix new basic_elixir
        cd basic_elixir
        # Add some sample code
        cat > lib/basic_elixir.ex << "EOFCODE"
defmodule BasicElixir do
  @moduledoc """
  A basic Elixir module for experimentation.
  """

  def hello(name \\ "World") do
    "Hello, #{name}!"
  end

  def add(a, b) do
    a + b
  end

  def factorial(0), do: 1
  def factorial(n) when n > 0 do
    n * factorial(n - 1)
  end
end
EOFCODE
        cd ..
    fi

    # 2. Phoenix web project
    if [ ! -d "web_experiment" ]; then
        mix phx.new web_experiment --no-install
        cd web_experiment
        mix deps.get

        # Configure database
        sed -i "s/username: \"postgres\"/username: \"vagrant\"/" config/dev.exs
        sed -i "s/password: \"postgres\"/password: \"sandbox123\"/" config/dev.exs

        mix ecto.create
        mix ecto.migrate
        cd ..
    fi

    # 3. LiveView project
    if [ ! -d "liveview_experiment" ]; then
        mix phx.new liveview_experiment --live --no-install
        cd liveview_experiment
        mix deps.get

        # Configure database
        sed -i "s/username: \"postgres\"/username: \"vagrant\"/" config/dev.exs
        sed -i "s/password: \"postgres\"/password: \"sandbox123\"/" config/dev.exs

        mix ecto.create
        mix ecto.migrate
        cd ..
    fi

    # 4. GenServer example
    if [ ! -d "genserver_experiment" ]; then
        mix new genserver_experiment --sup
        cd genserver_experiment

        cat > lib/counter.ex << "EOFCODE"
defmodule Counter do
  use GenServer

  # Client API
  def start_link(initial_value \\ 0) do
    GenServer.start_link(__MODULE__, initial_value, name: __MODULE__)
  end

  def get() do
    GenServer.call(__MODULE__, :get)
  end

  def increment() do
    GenServer.cast(__MODULE__, :increment)
  end

  def decrement() do
    GenServer.cast(__MODULE__, :decrement)
  end

  # Server Callbacks
  def init(initial_value) do
    {:ok, initial_value}
  end

  def handle_call(:get, _from, state) do
    {:reply, state, state}
  end

  def handle_cast(:increment, state) do
    {:noreply, state + 1}
  end

  def handle_cast(:decrement, state) do
    {:noreply, state - 1}
  end
end
EOFCODE
        cd ..
    fi
'

# Setup sandbox environment variables and helpful aliases
cat >> /home/vagrant/.bashrc << 'EOF'

# Sandbox environment variables
export MIX_ENV=sandbox
export DATABASE_URL="postgresql://vagrant:sandbox123@localhost/vagrant_sandbox"

# Sandbox aliases and functions
alias play='cd ~/basic_elixir && iex -S mix'
alias web='cd ~/web_experiment && mix phx.server'
alias live='cd ~/liveview_experiment && mix phx.server'
alias counter='cd ~/genserver_experiment && iex -S mix'

# Quick project creation function
create_project() {
    if [ -z "$1" ]; then
        echo "Usage: create_project <project_name> [type]"
        echo "Types: basic, phoenix, liveview, nerves"
        return 1
    fi

    case "$2" in
        "phoenix")
            mix phx.new "$1" --no-install
            ;;
        "liveview")
            mix phx.new "$1" --live --no-install
            ;;
        "nerves")
            mix nerves.new "$1"
            ;;
        *)
            mix new "$1"
            ;;
    esac
}

# Show current environment
echo "🏖️  Sandbox Environment Ready!"
echo "Mix environment: $MIX_ENV"
echo "Projects available:"
echo "  ~/basic_elixir        - Basic Elixir project"
echo "  ~/web_experiment      - Phoenix web app"
echo "  ~/liveview_experiment - Phoenix LiveView app"
echo "  ~/genserver_experiment - GenServer example"
echo ""
echo "Quick commands:"
echo "  play    - Start basic Elixir REPL"
echo "  web     - Start Phoenix web server"
echo "  live    - Start LiveView server"
echo "  counter - Start GenServer example"
echo "  create_project <name> [type] - Create new project"
echo ""
echo "This is your playground - break things and learn!"
EOF

chown vagrant:vagrant /home/vagrant/.bashrc

echo "=== Sandbox environment setup completed ==="
