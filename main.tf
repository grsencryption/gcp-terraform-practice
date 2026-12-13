terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.0"
    }
  }
}

variable "project_id" {
  type = string
}

provider "google" {
  project = var.project_id
  region  = "asia-south1"
  zone    = "asia-south1-a"
}

# 1. Enable required APIs

resource "google_project_service" "apis" {
  for_each = toset([
    "compute.googleapis.com",
    "iam.googleapis.com",
    "osconfig.googleapis.com",
    "iap.googleapis.com"
  ])

  service            = each.value
  disable_on_destroy = false
}

# 2. Create custom VPC

resource "google_compute_network" "vpc" {
  name                    = "app-vpc"
  auto_create_subnetworks = false
  routing_mode            = "REGIONAL"

  depends_on = [
    google_project_service.apis["compute.googleapis.com"]
  ]
}

# 3. Create custom subnet

resource "google_compute_subnetwork" "subnet" {
  name                     = "app-subnet"
  ip_cidr_range            = "10.10.0.0/24"
  region                   = "asia-south1"
  network                  = google_compute_network.vpc.id
  private_ip_google_access = true
}

# 4. Create service account

resource "google_service_account" "vm_agent" {
  account_id   = "vm-manager-agent"
  display_name = "VM Manager agent"

  depends_on = [
    google_project_service.apis["iam.googleapis.com"]
  ]
}

# 5. Create three private VMs

resource "google_compute_instance" "app" {
  for_each = toset(["app-01", "app-02", "app-03"])

  name         = each.key
  machine_type = "e2-micro"

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
      type  = "pd-balanced"
      size  = 10
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.subnet.id
  }

  # Enable VM Manager

  metadata = {
    "enable-osconfig" = "TRUE"
  }

  service_account {
    email  = google_service_account.vm_agent.email
    scopes = ["cloud-platform"]
  }

  labels = {
    patch_group = "app"
  }

  depends_on = [google_project_service.apis]
}

# 6. Display private IP addresses

output "vm_private_ips" {
  value = {
    for name, vm in google_compute_instance.app :
    name => vm.network_interface[0].network_ip
  }
}

# 3.1 Create Proxy-only subnet

resource "google_compute_subnetwork" "proxy_subnet" {
  name          = "app-proxy-subnet"
  ip_cidr_range = "10.10.2.0/23"
  region        = "asia-south1"
  network       = google_compute_network.vpc.id

  purpose = "REGIONAL_MANAGED_PROXY"
  role    = "ACTIVE"
}

# 7. Allow SSH through IAP

resource "google_compute_firewall" "allow_iap_ssh" {
  name      = "allow-iap-ssh"
  network   = google_compute_network.vpc.id
  direction = "INGRESS"
  priority  = 1000

  source_ranges = ["35.235.240.0/20"]

  target_service_accounts = [
    google_service_account.vm_agent.email
  ]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  depends_on = [google_project_service.apis]
}