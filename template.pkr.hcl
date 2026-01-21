packer {
  required_plugins {
    name = {
      version = "~> 1"
      source  = "github.com/hashicorp/proxmox"
    }
  }
}

source "proxmox-iso" "ubuntu-server-template" {
  # Proxmox API
  proxmox_url               = var.pm_api_endpoint
  username                  = var.pm_username
  token                     = var.pm_token
  insecure_skip_tls_verify  = true

  # VM Identification
  vm_id           = var.pm_id
  template_name   = "ubuntu-server-template"
  node            = var.pm_node

  # Resources
  cores      = "2"
  memory     = "4096"
  cpu_type   = "host"
  machine    = "q35"
  bios       = "ovmf"
  os         = "l26"

  efi_config {
    efi_storage_pool  = "local-lvm"
    efi_format        = "raw"
    pre_enrolled_keys = true
  }

  # Disks
  scsi_controller = "virtio-scsi-single"
  disks {
    disk_size     = "16G"
    format        = "raw"
    storage_pool  = "local-lvm"
    type          = "scsi"
    ssd           = true
    io_thread     = true
  }


  # Network
  network_adapters {
    bridge = "vmbr0"
    model  = "virtio"
  }

  # Boot / ISO
  boot_iso {
    iso_file  = var.pm_iso_file
    unmount   = true
  }

  http_directory  = "./files"
  boot            = "c"
  boot_wait       = "5s"
  boot_command    = [
    "<esc><wait>",
    "e<wait>",
    "<down><down><down><end>",
    "<bs><bs><bs><bs><wait>",
    "autoinstall ds=nocloud-net\\;s=http://{{ .HTTPIP }}:{{ .HTTPPort }}/ ---<wait>",
    "<f10><wait>"
  ]

  # Cloud-init
  cloud_init              = true
  cloud_init_storage_pool = "local-lvm"
  ssh_username            = "ubuntu"
  ssh_password            = "ubuntu"
  ssh_timeout             = "20m"
  qemu_agent              = true
}

build {
  name = "ubuntu-server-noble-numbat"
  sources = ["source.proxmox-iso.ubuntu-server-template"]

  provisioner "shell" {
    inline = [
      "while [ ! -f /var/lib/cloud/instance/boot-finished ]; do echo 'Waiting for cloud-init...'; sleep 1; done",
      "sudo rm /etc/ssh/ssh_host_*",
      "sudo truncate -s 0 /etc/machine-id",
      "sudo apt -y autoremove --purge",
      "sudo apt -y clean",
      "sudo apt -y autoclean",
      "sudo cloud-init clean",
      "sudo rm -f /etc/cloud/cloud.cfg.d/subiquity-disable-cloudinit-networking.cfg",
      "sudo rm -f /etc/netplan/00-installer-config.yaml",
      "sudo sync"
    ]
  }

  provisioner "file" {
    source = "files/99-pve.cfg"
    destination = "/tmp/99-pve.cfg"
  }

  provisioner "shell" {
    inline = [ "sudo cp /tmp/99-pve.cfg /etc/cloud/cloud.cfg.d/99-pve.cfg" ]
  }

  provisioner "shell" {
    inline = [ "pipx install --include-deps ansible" ]
  }

  provisioner "file" {
    source      = "files/install-docker.sh"
    destination = "/tmp/install-docker.sh"
  }

  provisioner "shell" {
    inline = [
      "chmod +x /tmp/install-docker.sh",
      "sudo /tmp/install-docker.sh"
    ]
  }
}
