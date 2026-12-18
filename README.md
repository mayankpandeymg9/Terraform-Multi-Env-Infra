# Terraform Multi-Environment Infrastructure on Google Cloud

A Terraform project that provisions a repeatable Google Cloud infrastructure foundation for **development, staging, and production** environments. It creates six Compute Engine virtual machines (two per environment), applies environment labels, configures network access, and exposes the instances' external IP addresses through Terraform outputs.

## Problem Statement

Managing infrastructure for development, staging, and production environments manually can lead to inconsistent configurations, repetitive provisioning work, and limited visibility into the resources deployed in each environment. Recreating or scaling environments by hand also makes infrastructure changes harder to review and reproduce.

This project addresses that problem by using **Terraform Infrastructure as Code (IaC)** to define and provision a consistent, repeatable set of Google Cloud resources. The infrastructure is organized by environment through instance names, labels, and Terraform outputs, making it easier to identify and manage the resources associated with each environment.

## Project Objectives

- Provision Google Compute Engine instances using Terraform.
- Create separate logical groups for `dev`, `stage`, and `prod`.
- Maintain a consistent VM configuration across environments.
- Configure firewall access for HTTP and SSH.
- Use SSH public-key metadata for VM access.
- Retrieve instance names and external IP addresses through Terraform outputs.

## Architecture Overview

The current configuration provisions:

| Environment | Compute Engine instances |
|---|---:|
| Development (`dev`) | 2 |
| Staging (`stage`) | 2 |
| Production (`prod`) | 2 |
| **Total** | **6** |

Each instance is configured with:
- Ubuntu 22.04 LTS image
- `e2-micro` machine type by default
- 10 GB `pd-balanced` boot disk
- An external IP address
- A common network tag used by the project's firewall rules
- Environment and management labels

The instances use the **default VPC network** in the selected Google Cloud project. The `dev`, `stage`, and `prod` environments are logical groupings in this configuration; they are not separate projects, VPC networks, or isolated security boundaries.

## Google Cloud Resources

| Resource | Purpose |
|---|---|
| `google_compute_instance` | Creates the six virtual machines |
| `google_compute_firewall` | Allows inbound HTTP traffic on TCP port 80 |
| `google_compute_firewall` | Allows inbound SSH traffic on TCP port 22 |
| `data.google_compute_network` | Looks up the project's default VPC network |

## Repository Structure

```text
Terraform-Multi-Env-Infra/
├── main.tf                     # Network lookup, firewall rules, and VM instances
├── provider.tf                 # Terraform and Google provider configuration
├── variables.tf                # Input variables and environment definitions
├── output.tf                   # Instance names and external IP outputs
├── terraform.tfvars.example    # Example project configuration
└── README.md
```

## Prerequisites

Before deploying, make sure you have:

- A Google Cloud project with billing enabled
- Terraform CLI version 1.5.0 or later
- Google Cloud CLI (`gcloud`)
- Permission to create Compute Engine instances, firewall rules, and use the selected network
- The Compute Engine API enabled
- An SSH public key available locally at `~/.ssh/appKey.pub` (or update the path in `main.tf`)

## Configuration

### 1. Authenticate with Google Cloud

```bash
gcloud auth application-default login
```

Set the project to use:

```bash
gcloud config set project YOUR_PROJECT_ID
```

Enable the Compute Engine API:

```bash
gcloud services enable compute.googleapis.com
```

### 2. Set Terraform variables

Create your local variables file from the example:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Set the Google Cloud project ID and desired region and zone in `terraform.tfvars`. For example:

```hcl
project_id  = "your-gcp-project-id"
region_name = "asia-south1"
zone_name   = "asia-south1-a"
```

Use a region and zone where the selected machine type is available. Keep `terraform.tfvars` local if it contains environment-specific values; do not commit credentials or private keys.

### 3. Prepare an SSH key

The configuration reads the public key from `~/.ssh/appKey.pub` and adds it to instance metadata. If you do not already have a key at that path, create one:

```bash
ssh-keygen -t rsa -b 4096 -f ~/.ssh/appKey
```

Only the public key is added to the VM metadata. Keep the private key secure.

## Deploy the Infrastructure

Run these commands from the directory containing the Terraform files:

```bash
terraform init
terraform fmt -recursive
terraform validate
terraform plan
```

Review the plan to confirm the project, region, zone, instance count, and firewall rules. If the plan is correct, deploy:

```bash
terraform apply
```

To remove the resources created by this configuration when they are no longer needed:

```bash
terraform destroy
```

Review the destroy plan before confirming.

## View Terraform Outputs

Get the external IP addresses grouped by environment:

```bash
terraform output instance_public_ips
```

Get the instance names grouped by environment:

```bash
terraform output instance_names
```

## Security and Cost Considerations

- **Restrict SSH:** The current SSH firewall rule allows TCP port 22 from `0.0.0.0/0`. Before deployment, change `source_ranges` in `google_compute_firewall.allow_ssh` to your trusted public IP address in CIDR notation (for example, `203.0.113.10/32`).
- **HTTP exposure:** The HTTP firewall rule allows TCP port 80 from `0.0.0.0/0`. Keep this only if the instances need to serve public HTTP traffic.
- **Environment isolation:** The three environments are grouped using names and labels but share the same Google Cloud project and default VPC. Use separate projects, networks, and IAM policies if stronger isolation is required.
- **Costs:** The configuration creates six VMs, boot disks, and external IP addresses. Actual charges depend on region, machine type, disk, network usage, and current Google Cloud pricing. Review the plan and estimate costs before applying.
- **Credentials:** Use Application Default Credentials or an approved workload identity approach. Do not store service-account private keys in the repository.

## Customization

The main settings are defined in `variables.tf`:

- `project_id` — Google Cloud project ID
- `region_name` — deployment region
- `zone_name` — Compute Engine zone
- `app_name` — application/resource naming prefix
- `machine_type` — VM machine type
- `ssh_user` — Linux username associated with the SSH public key

The environment counts are defined in the `local.environments` map in `variables.tf`. Update those values to change the number of instances provisioned per environment.

## What I Practised

Through this project, I worked with:

- Terraform configuration, variables, locals, and outputs
- Google Cloud provider configuration
- Google Compute Engine
- VPC network data sources and firewall rules
- SSH public-key metadata
- Resource iteration with `for_each`
- Environment-based naming and labels
- Terraform planning, validation, deployment, and teardown

## Author

**Mayank Pandey**

GitHub: [@mayankpandeymg9](https://github.com/mayankpandeymg9)