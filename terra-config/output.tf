output "instance_public_ips" {
  description = "External IP addresses grouped by environment"
  value = {
    for env in distinct([for instance in values(google_compute_instance.tester) : instance.labels.environment]) :
    env => [
      for instance in values(google_compute_instance.tester) :
      instance.network_interface[0].access_config[0].nat_ip
      if instance.labels.environment == env
    ]
  }
}

output "instance_names" {
  description = "Compute Engine instance names grouped by environment"
  value = {
    for env in distinct([for instance in values(google_compute_instance.tester) : instance.labels.environment]) :
    env => [
      for instance in values(google_compute_instance.tester) : instance.name
      if instance.labels.environment == env
    ]
  }
}
