# -*- mode: ruby -*-
# vi: set ft=ruby :

Vagrant.configure("2") do |config|
  # Base box for all environments
  config.vm.box = "generic/ubuntu2204"

  # Common provisioning script for all environments
  config.vm.provision "shell", path: "scripts/common.sh"

  # Development Environment
  config.vm.define "development" do |dev|
    dev.vm.hostname = "elixir-dev"
    dev.vm.network "private_network", ip: "192.168.56.10"
    dev.vm.network "forwarded_port", guest: 4000, host: 4000 # Phoenix default port
    dev.vm.network "forwarded_port", guest: 4001, host: 4001 # Phoenix LiveReload

    dev.vm.provider :libvirt do |libvirt|
      libvirt.memory = 2048
      libvirt.cpus = 2
    end

    # Development-specific provisioning
    dev.vm.provision "shell", path: "scripts/development.sh"
    dev.vm.provision "shell", inline: <<-SHELL
      echo "export MIX_ENV=dev" >> /home/vagrant/.bashrc
      echo "Development environment ready!"
    SHELL
  end

  # Staging Environment
  config.vm.define "staging" do |staging|
    staging.vm.hostname = "elixir-staging"
    staging.vm.network "private_network", ip: "192.168.56.20"
    staging.vm.network "forwarded_port", guest: 4000, host: 4020

    staging.vm.provider :libvirt do |libvirt|
      libvirt.memory = 1024
      libvirt.cpus = 1
    end

    # Staging-specific provisioning
    staging.vm.provision "shell", path: "scripts/staging.sh"
    staging.vm.provision "shell", inline: <<-SHELL
      echo "export MIX_ENV=staging" >> /home/vagrant/.bashrc
      echo "Staging environment ready!"
    SHELL
  end

  # Sandbox Environment
  config.vm.define "sandbox" do |sandbox|
    sandbox.vm.hostname = "elixir-sandbox"
    sandbox.vm.network "private_network", ip: "192.168.56.30"
    sandbox.vm.network "forwarded_port", guest: 4000, host: 4030

    sandbox.vm.provider :libvirt do |libvirt|
      libvirt.memory = 1024
      libvirt.cpus = 1
    end

    # Sandbox-specific provisioning
    sandbox.vm.provision "shell", path: "scripts/sandbox.sh"
    sandbox.vm.provision "shell", inline: <<-SHELL
      echo "export MIX_ENV=sandbox" >> /home/vagrant/.bashrc
      echo "Sandbox environment ready - experiment away!"
    SHELL
  end

  # Production-like Environment (bonus)
  config.vm.define "production", autostart: false do |prod|
    prod.vm.hostname = "elixir-prod"
    prod.vm.network "private_network", ip: "192.168.56.40"
    prod.vm.network "forwarded_port", guest: 4000, host: 4040

    prod.vm.provider :libvirt do |libvirt|
      libvirt.memory = 4096
      libvirt.cpus = 2
    end

    # Production-specific provisioning
    prod.vm.provision "shell", path: "scripts/production.sh"
    prod.vm.provision "shell", inline: <<-SHELL
      echo "export MIX_ENV=prod" >> /home/vagrant/.bashrc
      echo "Production environment ready!"
    SHELL
  end
end
