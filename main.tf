data "aws_ssm_parameter" "ubuntu_ami" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

locals {
  ssh_key_path = abspath(pathexpand(var.ssh_private_key_path))
}

resource "aws_key_pair" "builder" {
  key_name_prefix = "builder-"
  public_key      = file("${local.ssh_key_path}.pub")
}

resource "aws_instance" "builder" {
  ami                         = data.aws_ssm_parameter.ubuntu_ami.value
  instance_type               = var.instance_type
  subnet_id                   = data.aws_subnet.public.id
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.builder.id]
  key_name                    = aws_key_pair.builder.key_name
  user_data                   = replace(file("${path.module}/scripts/install-docker.sh"), "\r\n", "\n")
  user_data_replace_on_change = true

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    encrypted   = true
    volume_type = "gp3"
  }

  tags = { Name = "builder" }
}

resource "terraform_data" "verify_docker" {
  triggers_replace = aws_instance.builder.id

  provisioner "local-exec" {
    interpreter = [
      "ssh", "-i", local.ssh_key_path,
      "-o", "BatchMode=yes", "-o", "IdentitiesOnly=yes",
      "-o", "ConnectionAttempts=60", "-o", "ConnectTimeout=5",
      "-o", "StrictHostKeyChecking=accept-new",
      "-o", "HostKeyAlias=${aws_instance.builder.id}",
      "ubuntu@${aws_instance.builder.public_ip}"
    ]
    command = "sudo timeout 15m cloud-init status --wait && sudo -iu ubuntu docker info >/dev/null && sudo -iu ubuntu docker compose version"
  }
}
