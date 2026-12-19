data "yandex_compute_image" "ubuntu" {
  family = "ubuntu-2404-lts"
}

data "yandex_dns_zone" "student" {
  name      = local.dns_zone_name
  folder_id = local.folder_id

  lifecycle {
    postcondition {
      condition = (
        self.public &&
        self.zone == "${local.prefix}.itiscl.ru."
      )
      error_message = "The existing DNS zone must be public and match the student account."
    }
  }
}