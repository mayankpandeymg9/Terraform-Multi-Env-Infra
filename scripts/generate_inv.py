
import json

terraform_output_path = "terra-config/output.json"
inventory_path = "ansible/inventory/hosts.ini"

project = "multi-env-infra"
zone = "us-east1-b"
ssh_key = "/home/mayan/.ssh/google_compute_engine"
known_hosts = "/home/mayan/.ssh/google_compute_known_hosts"

# Map VM names to their GCP instance IDs.
instance_ids = {
    "dev": {
        "dev-1": "2441422966446456169",
    },
    "stage": {
        "stage-1": "6616490555251981673",
    },
    "prod": {
        "prod-1": "6792697275107082072",
    },
}

with open(terraform_output_path, "r") as f:
    data = json.load(f)

with open(inventory_path, "w") as inv:
    for env, ips in data.items():
        inv.write(f"[{env}]\n")

        for index, ip in enumerate(ips, start=1):
            vm_name = f"{env}-{index}"
            instance_id = instance_ids.get(env, {}).get(vm_name)

            if not instance_id:
                raise ValueError(f"Missing GCP instance ID for {vm_name}")

            inv.write(
                f"{vm_name} ansible_host=compute.{instance_id}\n"
            )

        inv.write(f"\n[{env}:vars]\n")
        inv.write("env=" + env + "\n")
        inv.write("ansible_user=mayan\n")
        inv.write(f"ansible_ssh_private_key_file={ssh_key}\n")
        inv.write("ansible_python_interpreter=/usr/bin/python3\n")
        inv.write(
            "ansible_ssh_common_args='"
            f'-o ProxyCommand="/usr/lib/google-cloud-sdk/platform/bundledpythonunix/bin/python3 '
            f'/usr/lib/google-cloud-sdk/lib/gcloud.py compute start-iap-tunnel '
            f'%h 22 --listen-on-stdin --project={project} --zone={zone} '
            f'--verbosity=warning" '
            f'-o HostKeyAlias=compute.%h '
            f'-o UserKnownHostsFile={known_hosts} '
            '-o StrictHostKeyChecking=yes'\n'
        )
        inv.write("\n")

print(f"Inventory generated successfully at {inventory_path}")
