resource "yandex_vpc_security_group" "nextcloud" {
  name        = "${local.prefix}-nextcloud-sg"
  description = "Security group for Nextcloud virtual machine"
  folder_id   = local.folder_id
  network_id  = yandex_vpc_network.nextcloud.id

  ingress {
    description    = "Allow incoming SSH connections"
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "Allow incoming HTTP connections"
    protocol       = "TCP"
    port           = 80
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description    = "Allow all outgoing IPv4 traffic"
    protocol       = "ANY"
    from_port      = 0
    to_port        = 65535
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}