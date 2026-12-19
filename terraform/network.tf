resource "yandex_vpc_network" "nextcloud" {
  name        = "${local.prefix}-nextcloud-network"
  description = "Virtual network for Nextcloud"
  folder_id   = local.folder_id
}

resource "yandex_vpc_subnet" "nextcloud" {
  name           = "${local.prefix}-nextcloud-subnet"
  description    = "Subnet for Nextcloud virtual machine"
  folder_id      = local.folder_id
  zone           = local.zone
  network_id     = yandex_vpc_network.nextcloud.id
  v4_cidr_blocks = [var.subnet_cidr]
}