resource "yandex_compute_instance" "nextcloud" {
  name        = "${local.prefix}-nextcloud-vm"
  description = "Virtual machine for Nextcloud"
  folder_id   = local.folder_id
  zone        = local.zone
  platform_id = "standard-v3"

  resources {
    cores         = 4
    memory        = 8
    core_fraction = 100
  }

  scheduling_policy {
    preemptible = true
  }

  boot_disk {
    auto_delete = true

    initialize_params {
      name     = "${local.prefix}-nextcloud-disk"
      image_id = data.yandex_compute_image.ubuntu.id
      type     = "network-ssd"
      size     = 20
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.nextcloud.id
    nat                = true
    security_group_ids = [yandex_vpc_security_group.nextcloud.id]
  }

  metadata = {
    ssh-keys = "ubuntu:${trimspace(file(local.pub-key))}"
  }

  lifecycle {
    ignore_changes = [
      boot_disk[0].initialize_params[0].image_id
    ]
  }
}