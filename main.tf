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

variable "subnet_name" {
  description = "Existing subnet in asia-south1"
  type        = string
}

provider "google" {
  project = var.project_id
  region  = "asia-south1"
  zone    = "asia-south1-a"
}

resource "google_project_service" "apis" {
  for_each = toset([
    "compute.googleapis.com",
    "iam.googleapis.com",
    "osconfig.googleapis.com",
  ])

  service            = each.value
  disable_on_destroy = false
}

resource "google_service_account" "vm_agent" {
  account_id   = "vm-manager-agent"
  display_name = "VM Manager agent"

  depends_on = [google_project_service.apis["iam.googleapis.com"]]
}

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
    subnetwork = var.subnet_name
  }

  # Activate the OS Config agent on each of these three VMs.
  metadata = {
    "enable-osconfig" = "TRUE"
  }

  service_account {
    email  = google_service_account.vm_agent.email
    scopes = ["cloud-platform"]
  }

  # Use this label to target the three VMs in a patch job.
  labels = {
    patch_group = "app"
  }

  depends_on = [google_project_service.apis]
}