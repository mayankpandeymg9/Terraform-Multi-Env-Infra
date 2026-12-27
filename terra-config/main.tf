
# Create one unmanaged instance group per environment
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

# Regional TCP health checks for each environment
resource "google_compute_region_health_check" "env" {
  for_each = local.environments

  name                = "${each.key}-http-health-check"
  region              = var.region_name
  check_interval_sec  = 5
  timeout_sec         = 5
  healthy_threshold   = 2
  unhealthy_threshold = 2

  tcp_health_check {
    port = "80"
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

# Public forwarding rules for each environment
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
