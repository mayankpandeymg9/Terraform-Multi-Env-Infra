# Multi-Environment Infrastructure on Google Cloud Platform

A hands-on DevOps project that combines **Terraform, Ansible, Google Cloud Platform (GCP), Linux, and Nginx** to provision and configure separate Development, Staging, and Production environments.

> **Project status:** Core infrastructure provisioning, environment-specific deployment, HTTP validation, backend health checks, and load-balancer traffic tests were completed. The VMs were stopped after testing to reduce compute costs. Persistent disks, load balancers, reserved IP addresses, and Cloud NAT may still incur charges.

## Table of contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Repository structure](#repository-structure)
- [Technology stack](#technology-stack)
- [Infrastructure provisioning with Terraform](#infrastructure-provisioning-with-terraform)
- [Networking](#networking)
- [Configuration management with Ansible](#configuration-management-with-ansible)
- [Deployment and validation](#deployment-and-validation)
- [Results](#results)
- [Troubleshooting and lessons learned](#troubleshooting-and-lessons-learned)
- [Future improvements](#future-improvements)

## Overview

The goal was to build three separate application environments on GCP:

| Environment | Compute instances | Web content |
|---|---:|---|
| Development | 2 | Development landing page |
| Staging | 2 | Staging landing page |
| Production | 2 | Portfolio page |

Each environment has its own regional external passthrough Network Load Balancer. Each load balancer forwards TCP traffic on port 80 to an instance group containing two private Compute Engine VMs.

A separate management VM was used to run Terraform, Ansible, and Google Cloud CLI commands.

## Architecture

![GCP VM inventory](docs/images/gcp-vm-inventory.png)

The high-level traffic flow is:

```text
                         Internet
                            |
             +--------------+--------------+
             |              |              |
          DEV LB         STAGE LB        PROD LB
             |              |              |
         dev-instance    stage-instance  prod-instance
           group           group           group
          /    \           /    \          /    \
       dev-1  dev-2     stage-1 stage-2  prod-1 prod-2
          |    |          |     |          |    |
        Nginx Nginx     Nginx Nginx      Nginx Nginx
```

### Infrastructure components

| Component | Implementation |
|---|---|
| Cloud provider | Google Cloud Platform |
| Infrastructure as Code | Terraform |
| Configuration management | Ansible |
| Compute | 6 application VMs + 1 management VM |
| Machine type | e2-micro |
| Operating system | Ubuntu 22.04 LTS |
| Web server | Nginx |
| Load balancing | Regional external passthrough Network Load Balancers |
| Backend health checks | TCP port 80 |
| Outbound connectivity | Cloud Router and Cloud NAT |
| Application protocol | HTTP |

## Repository structure

The Ansible portion of the repository follows this structure:

```text
Terraform-Multi-Env-Infra/
├── ansible/
│   ├── ansible.cfg
│   ├── inventory/
│   │   └── hosts.ini
│   ├── group_vars/
│   │   ├── dev.yml
│   │   ├── stage.yml
│   │   └── prod.yml
│   ├── playbook.yml
│   └── roles/
│       └── webserver/
│           ├── files/
│           │   ├── index-dev.html
│           │   ├── index-stage.html
│           │   └── index-prod.html
│           └── tasks/
│               └── main.yml
├── terra-config/
│   ├── main.tf
│   ├── variables.tf
│   └── output.tf
├── scripts/
├── deploy.sh
└── README.md
```

## Technology stack

- Google Cloud Platform
- Terraform
- Ansible
- Ubuntu / Linux
- Nginx
- Bash
- Git and GitHub

## Infrastructure provisioning with Terraform

Terraform was used to provision the Compute Engine instances and load-balancing resources.

The Terraform configuration includes:

- A data source for the default VPC network.
- Firewall rules for HTTP and SSH.
- Six Compute Engine application instances.
- Three reserved regional external IP addresses.
- Three instance groups.
- Three regional TCP health checks.
- Three regional backend services.
- Three forwarding rules.

### Terraform workflow

Run these commands from the Terraform configuration directory:

```bash
cd terra-config
terraform init
terraform validate
terraform plan
```

Review the plan carefully before applying:

```bash
terraform apply
```

Inspect the outputs:

```bash
terraform output
```

**Operational note:** Always inspect `terraform plan` before applying changes. Do not commit Terraform state files, service-account keys, private SSH keys, or other credentials to source control.

## Networking and outbound connectivity

The six application VMs use private internal IP addresses. They do not require individual public IP addresses to serve traffic through the load balancers.

Cloud Router and Cloud NAT were configured separately using Google Cloud CLI. Cloud NAT provided outbound connectivity so private VMs could reach external package repositories for software installation and updates.

**Scope note:** Cloud Router and Cloud NAT were configured manually and were not part of the Terraform-managed resources in this project iteration.

## Configuration management with Ansible

Ansible was used to configure all six application VMs and deploy the correct HTML file to each environment.

### Inventory groups

The inventory separates hosts into `dev`, `stage`, and `prod` groups. The actual inventory also defines the SSH user, private-key path, and Python interpreter.

Example structure:

```ini
[dev]
dev-1 ansible_host=<DEV_1_PRIVATE_IP>
dev-2 ansible_host=<DEV_2_PRIVATE_IP>

[stage]
stage-1 ansible_host=<STAGE_1_PRIVATE_IP>
stage-2 ansible_host=<STAGE_2_PRIVATE_IP>

[prod]
prod-1 ansible_host=<PROD_1_PRIVATE_IP>
prod-2 ansible_host=<PROD_2_PRIVATE_IP>
```

Replace the placeholders with the current private IP addresses when recreating the environment. Do not publish private keys or credentials.

### Group variables

Each inventory group has a corresponding variable file:

`group_vars/dev.yml`

```yaml
env: dev
```

`group_vars/stage.yml`

```yaml
env: stage
```

`group_vars/prod.yml`

```yaml
env: prod
```

The `env` variable selects the matching source file in the reusable role.

### Main playbook

```yaml
- name: Configure web servers
  hosts: all
  become: yes
  roles:
    - webserver
```

### Webserver role

The role performs three tasks:

1. Install Nginx using APT.
2. Copy the environment-specific HTML page to `/var/www/html/index.html`.
3. Restart the Nginx service.

The copy task uses:

```yaml
- name: Copy index.html
  become: yes
  ansible.builtin.copy:
    src: index-{{ env }}.html
    dest: /var/www/html/index.html
    mode: '0644'
```

### Ansible execution workflow

Run commands from the `ansible` directory:

```bash
cd ansible
ansible all -m ping
ansible-playbook playbook.yml --syntax-check
ansible-playbook playbook.yml --check
ansible-playbook playbook.yml
```

The `--check` command performs a dry run. Review its output before running the playbook without check mode.

### Deployment execution evidence

The playbook completed against all six application hosts. The screenshot below shows the installation, file-copy, service tasks, and play recap.

![Ansible deployment result](docs/images/ansible-deployment-result.png)

The deployment output showed zero failed and zero unreachable hosts. The production HTML file was updated on both production VMs after a local-versus-remote content difference was identified.

## Deployment and validation

Validation was performed at multiple levels rather than relying only on a successful playbook run.

### 1. VM startup and inventory

The application VMs were started before deployment and their internal IP addresses were checked.

![VM startup output](docs/images/vm-startup-output-redacted.png)

The GCP VM inventory was also reviewed in the Cloud Console.

### 2. Ansible connectivity

All six application VMs returned successful Ansible ping responses.

```bash
ansible all -m ping
```

### 3. HTTP checks on each VM

The Ansible URI module was used to confirm that each local Nginx service returned HTTP 200:

```bash
ansible all -b -m uri \
  -a "url=http://localhost status_code=200"
```

### 4. Environment-specific content

The HTML title was checked on each VM:

```bash
ansible all -b -m shell \
  -a "grep -o '<title>[^<]*</title>' /var/www/html/index.html"
```

Expected titles:

| Environment | HTML title |
|---|---|
| DEV | Dev Environment |
| STAGE | Staging Environment |
| PROD | Mayank Pandey – Portfolio |

### 5. Public load balancer checks

Each public load balancer was tested with `curl`:

```bash
curl -i http://<DEV_LOAD_BALANCER_IP>
curl -i http://<STAGE_LOAD_BALANCER_IP>
curl -i http://<PROD_LOAD_BALANCER_IP>
```

All three returned HTTP 200 with the expected environment-specific HTML.

### 6. Backend services and health

The backend services were listed using:

```bash
gcloud compute backend-services list \
  --project=<PROJECT_ID> \
  --regions=<REGION>
```

![Backend services](docs/images/backend-services.png)

Backend health was checked with:

```bash
gcloud compute backend-services get-health <BACKEND_SERVICE_NAME> \
  --region=<REGION> \
  --project=<PROJECT_ID>
```

All six application backends reported `HEALTHY` on TCP port 80.

### 7. Traffic distribution

To identify which backend served a request, a temporary `backend.txt` file containing each VM's name was placed on the six application servers. Repeated requests were sent through each public load balancer.

Observed results from ten requests per environment:

| Environment | Backend 1 | Backend 2 |
|---|---:|---:|
| DEV | 3 | 7 |
| STAGE | 3 | 7 |
| PROD | 6 | 4 |

These are observed sample counts, not a guaranteed traffic ratio. The test confirmed that both backends in each environment received requests.

All temporary diagnostic files were removed after testing.

## Results

| Validation | Result |
|---|---|
| Application VMs | 6/6 started successfully |
| Ansible connectivity | 6/6 successful |
| Nginx HTTP checks | 6/6 returned HTTP 200 |
| Environment-specific pages | 3/3 verified |
| Public load balancers | 3/3 returned HTTP 200 |
| Backend health | 6/6 healthy |
| Traffic test | Both backends reached in all environments |
| Temporary diagnostic files | Removed |

## Troubleshooting and lessons learned

### Outbound connectivity for private VMs

**Issue:** Package installation initially failed because the private VMs could not reach external package repositories.

**Resolution:** Configured Cloud Router and Cloud NAT to provide outbound connectivity without assigning public IP addresses to the application VMs.

### Undefined Ansible environment variable

**Issue:** The role referenced `{{ env }}`, but the variable had not been defined.

**Resolution:** Added `group_vars/dev.yml`, `group_vars/stage.yml`, and `group_vars/prod.yml`.

### Configuration drift in production

**Issue:** Ansible check mode predicted a change for the production HTML copy task.

**Investigation:** Compared local and remote checksums and inspected the HTML diff. A CSS link-color value differed.

**Resolution:** Selected the local repository file as the source of truth and deployed it to both production VMs.

### Verifying actual load-balancer distribution

**Issue:** HTTP 200 from a load balancer did not prove that both backends were receiving traffic.

**Resolution:** Used temporary backend-specific text files to identify which VM served each request. Both backends were observed in every environment, and the files were removed afterwards.

## Future improvements

The following improvements are planned for a future iteration:

- Use Ansible handlers so Nginx restarts only when relevant configuration or content changes.
- Standardize the SSH user setting between `ansible.cfg` and inventory.
- Restrict SSH firewall access to trusted source IP ranges.
- Manage Cloud Router and Cloud NAT through Terraform.
- Introduce reusable Terraform modules.
- Configure remote Terraform state storage.
- Distribute application VMs across multiple zones.
- Add CI/CD automation using GitHub Actions or Jenkins.
- Add monitoring and alerting using Prometheus and Grafana.
- Add automated security and configuration checks.

## Learning outcomes

This project provided hands-on experience with:

- Infrastructure as Code using Terraform.
- Multi-environment infrastructure design.
- GCP Compute Engine and networking.
- Ansible inventories, roles, playbooks, and group variables.
- Linux administration and Nginx.
- Load balancing and backend health checks.
- Troubleshooting configuration drift.
- Deployment verification and traffic testing.

---

**Cloud platform:** Google Cloud Platform  
**Infrastructure as Code:** Terraform  
**Configuration management:** Ansible  
**Web server:** Nginx  
**Operating system:** Ubuntu Linux
