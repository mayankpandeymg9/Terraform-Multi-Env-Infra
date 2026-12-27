
# Look up the default VPC network
data "google_compute_network" "default" {
  name = "default"
}

# Allow HTTP traffic to the VMs
resource "google_compute_firewall" "allow_http" {
  name    = "${var.app_name}-allow-http"
  network = data.google_compute_network.default.self_link

  allow {
    protocol = "tcp"
    ports    = ["80"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["${var.app_name}-vm"]
}

# Allow SSH traffic to the VMs
resource "google_compute_firewall" "allow_ssh" {
  name    = "${var.app_name}-allow-ssh"
  network = data.google_compute_network.default.self_link

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["${var.app_name}-vm"]
}

# Keep the existing six static IP reservations for now.
# We will release them in the next phase.
resource "google_compute_address" "static_ip" {
  for_each = {
    for instance in local.instances :
    instance.name => instance
  }

  name   = "${each.key}-static-ip"
  region = var.region_name
}

# Create all six environment VMs without individual public IPs
resource "google_compute_instance" "tester" {
  for_each = {
    for instance in local.instances :
    instance.name => instance
  }

  name         = each.value.name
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

  # Private network interface only
  network_interface {
    network = data.google_compute_network.default.self_link
  }

  metadata = {
    ssh-keys = "${var.ssh_user}:${file("~/.ssh/appKey.pub")}"
  }

  labels = merge(
    local.common_labels,
    {
      environment = each.value.env
    }
  )
}
