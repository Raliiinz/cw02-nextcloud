output "nextcloud_domain" {
  description = "Nextcloud domain name"
  value       = local.domain
}

output "dns_zone_name" {
  description = "Existing public DNS zone name"
  value       = data.yandex_dns_zone.student.name
}

output "ubuntu_image_id" {
  description = "Ubuntu 24.04 LTS image ID"
  value       = data.yandex_compute_image.ubuntu.id
}