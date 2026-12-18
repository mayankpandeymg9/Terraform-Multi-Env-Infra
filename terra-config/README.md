# AWS to Google Cloud Terraform conversion

This configuration provisions six Google Compute Engine VMs (two each for dev, stage, and prod), using Ubuntu 22.04, the default VPC network, external IPs, and firewall rules for HTTP (80) and SSH (22).

## Prerequisites

- Terraform 1.5 or later
- Google Cloud SDK (`gcloud`)
- A Google Cloud project with billing enabled
- Compute Engine API enabled
- An SSH public key at `~/.ssh/appKey.pub`

## Authenticate and configure

```bash
gcloud auth application-default login
gcloud config set project YOUR_PROJECT_ID
gcloud services enable compute.googleapis.com
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and set your actual `project_id`.

## Deploy

```bash
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```

## Get the public IPs

```bash
terraform output instance_public_ips
```

## Important security note

The original AWS rules allowed SSH from `0.0.0.0/0`; this conversion preserves that behavior. Restrict the `source_ranges` in `google_compute_firewall.allow_ssh` to your own trusted public IP/CIDR before using this in production. The HTTP rule remains open to the internet.

The GCP equivalent of an AWS key pair is configured through instance metadata (`ssh-keys`), rather than a separate key-pair resource. The AWS AMI lookup is replaced with the Ubuntu 22.04 image family. The original `output.json` contained example/masked IP addresses, so those values are not carried over; GCP assigns new external IPs at apply time.
