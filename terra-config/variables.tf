variable "project_id" {
  type        = string
  description = "multi-env-infra"
}

variable "region_name" {
  type        = string
  default     = "us-east1"
  description = "Google Cloud region"
}

variable "zone_name" {
  type        = string
  default     = "us-east1-b"
  description = "Google Cloud zone for Compute Engine instances"
}

variable "app_name" {
  type        = string
  default     = "terra-ansible-starter"
  description = "Name of the application"
}

variable "machine_type" {
  type        = string
  default     = "e2-micro"
  description = "Compute Engine machine type"
}

variable "ssh_user" {
  type        = string
  default     = "terraform"
  description = "Linux username associated with the SSH public key"
}

locals {
  environments = {
    dev   = 2
    stage = 2
    prod  = 2
  }

  instances = flatten([
    for env, count in local.environments : [
      for i in range(count) : {
        name = "${env}-${i + 1}"
        env  = env
      }
    ]
  ])

  common_labels = {
    application = "terra-ansible-starter"
    managed_by  = "terraform"
  }
}
