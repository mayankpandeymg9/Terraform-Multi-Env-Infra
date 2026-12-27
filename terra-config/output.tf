output "instance_details" {
  description = "Details of all environment VMs"

  value = {
    for name, instance in google_compute_instance.tester :
    name => {
      environment = instance.labels.environment
      internal_ip = instance.network_interface[0].network_ip
      public_ip   = google_compute_address.static_ip[name].address
    }
  }
}