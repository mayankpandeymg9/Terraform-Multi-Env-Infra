
# Look up the existing default VPC
data "google_compute_network" "default" {
  name = "default"
}

# Allow HTTP traffic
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

# Allow SSH traffic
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

# Six private Compute Engine VMs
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

# Three reserved public IPs for the load balancers
resource "google_compute_address" "lb_ip" {
  for_each = local.environments

  name         = "${each.key}-lb-ip"
  region       = var.region_name
  address_type = "EXTERNAL"
  network_tier = "PREMIUM"
}

# One unmanaged instance group per environment
resource "google_compute_instance_group" "env" {
  for_each = local.environments

  name = "${each.key}-instance-group"
  zone = var.zone_name

  instances = [
    for name, vm in google_compute_instance.tester :
    vm.self_link
    if vm.labels["environment"] == each.key
  ]
}

# Regional TCP health checks
resource "google_compute_region_health_check" "env" {
  for_each = local.environments

  name                = "${each.key}-http-health-check"
  region              = var.region_name
  check_interval_sec  = 5
  timeout_sec         = 5
  healthy_threshold   = 2
  unhealthy_threshold = 2

  tcp_health_check {
    port = 80
  }
}

# Regional backend services
resource "google_compute_region_backend_service" "env" {
  for_each = local.environments

  name                  = "${each.key}-backend-service"
  region                = var.region_name
  protocol              = "TCP"
  load_balancing_scheme = "EXTERNAL"

  health_checks = [
    google_compute_region_health_check.env[each.key].self_link
  ]

  backend {
    group          = google_compute_instance_group.env[each.key].self_link
    balancing_mode = "CONNECTION"
  }
}

# Public forwarding rules
resource "google_compute_forwarding_rule" "env" {
  for_each = local.environments

  name                  = "${each.key}-forwarding-rule"
  region                = var.region_name
  ip_protocol           = "TCP"
  port_range            = "80"
  load_balancing_scheme = "EXTERNAL"
  network_tier          = "PREMIUM"

  ip_address = google_compute_address.lb_ip[each.key].address

  backend_service = google_compute_region_backend_service.env[each.key].self_link
}
