import ipaddress
import json
import re
import subprocess
import sys
from pathlib import Path


ANSIBLE_DIR = Path(__file__).resolve().parent
TERRAFORM_DIR = ANSIBLE_DIR.parent / "terraform"
INVENTORY_PATH = ANSIBLE_DIR / "inventory.ini"


def get_terraform_outputs():
    result = subprocess.run(
        [
            "terraform",
            f"-chdir={TERRAFORM_DIR}",
            "output",
            "-json",
        ],
        check=True,
        stdout=subprocess.PIPE,
        text=True,
        timeout=30,
    )

    return json.loads(result.stdout)


def generate_inventory():
    outputs = get_terraform_outputs()

    public_ip = str(
        ipaddress.IPv4Address(
            outputs["vm_public_ip"]["value"]
        )
    )

    domain = outputs["nextcloud_domain"]["value"]

    if not isinstance(domain, str) or not re.fullmatch(
        r"files\.vvot[0-9]{2}\.itiscl\.ru",
        domain,
    ):
        raise ValueError("Invalid Nextcloud domain")

    inventory = (
        "[nextcloud]\n"
        f"nextcloud-vm ansible_host={public_ip} "
        "ansible_user=ubuntu "
        "ansible_python_interpreter=/usr/bin/python3 "
        f"nextcloud_domain={domain}\n"
    )

    INVENTORY_PATH.write_text(
        inventory,
        encoding="utf-8",
    )

    print(f"Inventory created: {INVENTORY_PATH}")
    print(f"Public IP: {public_ip}")
    print(f"Domain: {domain}")


def main():
    try:
        generate_inventory()
    except (
        OSError,
        subprocess.SubprocessError,
        ValueError,
        KeyError,
        TypeError,
    ) as error:
        print(
            f"Failed to generate inventory: {error}",
            file=sys.stderr,
        )
        return 1

    return 0


if __name__ == "__main__":
    sys.exit(main())