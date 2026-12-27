output "instance_internal_ips" {
  description = "Internal IP addresses grouped by environment"

  value = {
    for env in distinct([
      for instance in values(google_compute_instance.tester) :
      instance.labels.environment
    ]) :
    env => [
      for instance in values(google_compute_instance.tester) :
      instance.network_interface[0].network_ip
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
