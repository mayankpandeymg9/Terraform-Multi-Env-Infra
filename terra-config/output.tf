
output "instance_details" {
  description = "Details of all environment instances"

  value = {
    for name, instance in google_compute_instance.tester :
    name => {
      environment = instance.labels["environment"]
      internal_ip = instance.network_interface[0].network_ip
    }
  }
}


output "load_balancer_ips" {
  description = "Public IP addresses reserved for environment load balancers"

  value = {
    for env, ip in google_compute_address.lb_ip :
    env => ip.address
  }
}
