locals {
  folder_id = var.folder_id
  zone      = var.zone
  prefix    = "vvot${var.student_number}"
  domain    = "files.${local.prefix}.itiscl.ru"
  pub-key   = pathexpand(var.ssh_public_key_path)

  dns_zone_name = local.prefix
}