# Multi-Environment Elixir Vagrant Setup

This Vagrant configuration creates multiple isolated environments for Elixir development, each with different purposes and configurations.

## Prerequisites

1. Install Vagrant and libvirt:
```bash
sudo apt install vagrant
vagrant plugin install vagrant-libvirt
```

2. Install libvirt:
```bash
sudo apt install qemu-kvm libvirt-daemon-system libvirt-clients bridge-utils
sudo usermod -aG libvirt $USER
# Log out and back in
```

## Directory Structure

Create this directory structure:
```
elixir-environments/
├── Vagrantfile
├── README.md
└── scripts/
    ├── common.sh
    ├── development.sh
    ├── staging.sh
    └── sandbox.sh
```

## Environments

### 🔧 Development Environment
- **Purpose**: Daily development work
- **IP**: 192.168.56.10
- **Port**: 4000 (forwarded to host)
- **Features**:
  - Full debugging tools
  - Sample Phoenix app pre-configured
  - Development database
  - Hot reloading enabled

**Start:**
```bash
vagrant up development
vagrant ssh development
```

### 🚀 Staging Environment
- **Purpose**: Production-like testing
- **IP**: 192.168.56.20
- **Port**: 4020 (forwarded to host)
- **Features**:
  - Production-like configuration
  - Basic security (firewall)
  - Optimized for performance testing
  - Separate staging database

**Start:**
```bash
vagrant up staging
vagrant ssh staging
```

### 🏖️ Sandbox Environment
- **Purpose**: Learning and experimentation
- **IP**: 192.168.56.30
- **Port**: 4030 (forwarded to host)
- **Features**:
  - Multiple sample projects
  - Extra development tools
  - Safe environment to break things
  - Multiple databases (PostgreSQL, MySQL, SQLite)

**Start:**
```bash
vagrant up sandbox
vagrant ssh sandbox
```

### 🏭 Production Environment (Bonus)
- **Purpose**: Production simulation
- **IP**: 192.168.56.40
- **Port**: 4040 (forwarded to host)
- **Features**:
  - Release builds
  - Security hardening
  - Performance monitoring
  - Production database settings

**Start:**
```bash
vagrant up production
vagrant ssh production
```

## Usage Commands

### Managing VMs
```bash
# Start specific environment
vagrant up development

# Start all environments
vagrant up

# SSH into environment
vagrant ssh development

# Stop environment
vagrant halt development

# Destroy environment
vagrant destroy development

# Check status
vagrant status
vagrant global-status
```

### Inside Each Environment

**Development:**
```bash
cd ~/sample_app
mix phx.server          # Start Phoenix server
iex -S mix              # Interactive Elixir with project
mix test                # Run tests
```

**Staging:**
```bash
cd ~/app
MIX_ENV=staging mix phx.server  # Start in staging mode
MIX_ENV=staging mix release     # Create release build
```

**Sandbox:**
```bash
play                    # Start basic Elixir REPL
web                     # Start Phoenix web server
live                    # Start LiveView server
counter                 # Start GenServer example
create_project myapp phoenix  # Create new Phoenix project
```

## Network Access

- **Development**: http://localhost:4000 or http://192.168.56.10:4000
- **Staging**: http://localhost:4020 or http://192.168.56.20:4000
- **Sandbox**: http://localhost:4030 or http://192.168.56.30:4000
- **Production**: http://localhost:4040 or http://192.168.56.40:4000

## What Each Environment Teaches You

### Development Environment
- How to set up a normal Elixir development workflow
- Phoenix framework basics
- Database integration with Ecto
- Interactive development with `iex`

### Staging Environment
- How production-like environments work
- Configuration management across environments
- Release building and deployment
- Basic security considerations

### Sandbox Environment
- Elixir language fundamentals
- Different types of Elixir applications
- GenServer and OTP concepts
- Experimentation without fear of breaking things

## Customization

Each environment can be customized by:
1. Modifying the respective script in `scripts/`
2. Adding environment-specific configuration in `Vagrantfile`
3. Running `vagrant provision <env>` to re-run setup scripts

## Troubleshooting

### Permission Issues
```bash
sudo usermod -aG libvirt $USER
newgrp libvirt
```

### Network Issues
```bash
# Check if VMs are running
virsh list --all

# Restart libvirt
sudo systemctl restart libvirtd
```

### Clean Start
```bash
vagrant destroy -f
vagrant up
```

## Next Steps

1. Start with the **sandbox** environment to learn Elixir basics
2. Move to **development** for building real applications
3. Use **staging** for testing production-like deployments
4. Try **production** when you're ready for advanced deployment topics

Each environment builds on the previous one, giving you a complete learning path from beginner to advanced Elixir development!
