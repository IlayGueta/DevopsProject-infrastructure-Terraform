output "builder_public_ip" {
  description = "Public IPv4 address of the builder."
  value       = aws_instance.builder.public_ip
}

output "ssh_private_key_path" {
  description = "Local path to the SSH identity used to access the builder."
  value       = local.ssh_key_path
  sensitive   = true
}

output "security_group_id" {
  description = "ID of the builder security group."
  value       = aws_security_group.builder.id
}
