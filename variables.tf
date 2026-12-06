variable "aws_region" {
  description = "AWS region for the builder."
  type        = string
  default     = "eu-north-1"
}

variable "instance_type" {
  description = "x86_64 EC2 instance type for the Docker host."
  type        = string
  default     = "t3.micro"
}

variable "allowed_ipv4_cidr" {
  description = "Public IPv4 address of the operator in /32 CIDR notation."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.allowed_ipv4_cidr)) && endswith(var.allowed_ipv4_cidr, "/32")
    error_message = "Enter a single IPv4 address with a /32 prefix."
  }
}

variable "ssh_private_key_path" {
  description = "Local OpenSSH key path. Its public key must exist alongside it with the .pub suffix."
  type        = string
  default     = "~/.ssh/devops-builder"
}
