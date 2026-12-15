terraform {
  required_version = ">= 1.5"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }
  # En un entorno real el state va en un bucket de GCS (remote backend con locking):
  # backend "gcs" { bucket = "mi-bucket-tfstate" prefix = "gke-lab" }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

resource "google_project_service" "apis" {
  for_each           = toset(["container.googleapis.com", "artifactregistry.googleapis.com"])
  service            = each.value
  disable_on_destroy = false
}

resource "google_artifact_registry_repository" "repo" {
  location      = var.region
  repository_id = "apps"
  format        = "DOCKER"
  depends_on    = [google_project_service.apis]
}

# Clúster zonal: la cuota de gestión la cubre el crédito del free tier
resource "google_container_cluster" "gke" {
  name                     = "lab-cluster"
  location                 = var.zone
  remove_default_node_pool = true
  initial_node_count       = 1
  deletion_protection      = false
  depends_on               = [google_project_service.apis]
}

resource "google_container_node_pool" "spot" {
  name       = "spot-pool"
  cluster    = google_container_cluster.gke.name
  location   = var.zone
  node_count = 1

  node_config {
    machine_type = "e2-medium"
    spot         = true # hasta ~70% más barato; Google puede reclamar el nodo
    disk_size_gb = 30
    oauth_scopes = ["https://www.googleapis.com/auth/cloud-platform"]
  }
}
