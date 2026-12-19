output "vm_public_ip" {
  description = "Public IPv4 address of the Nextcloud virtual machine"
  value       = yandex_compute_instance.nextcloud.network_interface[0].nat_ip_address
}

output "nextcloud_domain" {
  description = "Nextcloud domain name"
  value       = local.domain
}

output "dns_zone_name" {
  description = "Existing public DNS zone name"
  value       = data.yandex_dns_zone.student.name
}