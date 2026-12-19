variable "folder_id" {
  description = "Yandex Cloud folder ID"
  type        = string
  nullable    = false
}

variable "student_number" {
  description = "Two-digit student account number"
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9]{2}$", var.student_number))
    error_message = "Student number must contain exactly two digits."
  }
}

variable "zone" {
  description = "Yandex Cloud availability zone"
  type        = string
  default     = "ru-central1-d"
}

variable "ssh_public_key_path" {
  description = "Path to the public SSH key"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

variable "subnet_cidr" {
  description = "Private IPv4 CIDR of the subnet"
  type        = string
  default     = "10.42.0.0/24"

  validation {
    condition = (
      can(cidrnetmask(var.subnet_cidr)) &&
      endswith(var.subnet_cidr, "/24") &&
      can(regex(
        "^(10\\.|172\\.(1[6-9]|2[0-9]|3[01])\\.|192\\.168\\.)",
        var.subnet_cidr
      ))
    )
    error_message = "Subnet CIDR must be a private IPv4 /24 network."
  }
}