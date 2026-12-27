
# Look up the default VPC
data "google_compute_network" "default" {
  name = "default"
}

# Allow HTTP traffic
resource "google_compute_firewall" "allow_http" {
  name    = "${var.app_name}-allow-http"
  network = data.google_compute_network.default.name

  direction     = "INGRESS"
  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["${var.app_name}-vm"]

  allow {
    protocol = "tcp"
    ports    = ["80"]
  }
}

# Allow SSH traffic
# Restrict source_ranges to your trusted IP before production use.
resource "google_compute_firewall" "allow_ssh" {
  name    = "${var.app_name}-allow-ssh"
  network = data.google_compute_network.default.name

  direction     = "INGRESS"
  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["${var.app_name}-vm"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

# Reserve one static IP per VM
resource "google_compute_address" "static_ip" {
  for_each = {
    for instance in local.instances :
    instance.name => instance
  }

  name   = "${each.key}-static-ip"
  region = var.region_name
}

# Create six Compute Engine VMs
resource "google_compute_instance" "tester" {
  for_each = {
    for inst in local.instances :
    inst.name => inst.env
  }

  name         = each.key
  machine_type = var.machine_type
  zone         = var.zone_name

  tags = ["${var.app_name}-vm"]

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2204-lts"
      size  = 10
      type  = "pd-balanced"
    }
  }

  network_interface {
    network = data.google_compute_network.default.self_link

    access_config {
      nat_ip = google_compute_address.static_ip[each.key].address
    }
  }

  metadata = {
    ssh-keys = "${var.ssh_user}:${trimspace(file(pathexpand("~/.ssh/appKey.pub")))}"
  }

  labels = merge(local.common_labels, {
    environment = each.value
  })
}
