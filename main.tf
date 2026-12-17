terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

provider "google" {
  project = var.gcp_project_id
  region  = "asia-east1"
  zone    = "asia-east1-a"
}

variable "gcp_project_id" {
  type    = string
  default = "gen-lang-client-0008103144"
}

resource "google_compute_firewall" "cloudphone_webrtc_firewall" {
  name    = "allow-cloudphone-webrtc-and-signaling"
  network = "default"

  allow {
    protocol = "tcp"
    ports    = ["8443", "18443-18500"]
  }

  allow {
    protocol = "udp"
    ports    = ["3478", "40000-49999"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["cloudphone-gpu-host"]
}

resource "google_compute_instance" "redroid_gpu_node" {
  name         = "cloudphone-redroid-gpu-01"
  machine_type = "g2-standard-8"
  tags         = ["cloudphone-gpu-host"]

  scheduling {
    on_host_maintenance = "TERMINATE"
    automatic_restart   = true
  }

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
      size  = 200
      type  = "pd-ssd"
    }
  }

  network_interface {
    network = "default"
    access_config {}
  }

  metadata_startup_script = <<-EOT
    #!/bin/bash
    set -euxo pipefail
    apt-get update && apt-get install -y linux-modules-extra-$(uname -r) docker.io docker-compose-v2 android-tools-adb
    modprobe binder_linux devices="binder,hwbinder,vndbinder"
    mkdir -p /dev/binderfs
    mount -t binder binder /dev/binderfs || true
    systemctl enable --now docker
  EOT
}
