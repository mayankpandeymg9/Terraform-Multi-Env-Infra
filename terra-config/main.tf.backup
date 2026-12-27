# Use the default VPC network, equivalent to the default VPC lookup in AWS.
data "google_compute_network" "default" {
  name = "default"
}

# Allow HTTP traffic to the instances.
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

# Allow SSH traffic. For production, restrict source_ranges to your trusted IP/CIDR.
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

# Six Compute Engine VMs: two each for dev, stage, and prod.
resource "google_compute_address" "static_ip" {
  for_each = {
    for instance in local.instances :
    instance.name => instance
  }

  name   = "${each.key}-static-ip"
  region = var.region_name
  }

  network_interface {
  network = data.google_compute_network.default.self_link

  access_config {
    nat_ip = google_compute_address.static_ip[each.key].address
  }
}