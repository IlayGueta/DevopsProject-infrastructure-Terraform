# Use the existing AWS default network rather than creating a new VPC.
data "aws_vpc" "default" {
  default = true
}

# Select the default subnet in the region's a availability zone.
data "aws_subnet" "public" {
  vpc_id            = data.aws_vpc.default.id
  availability_zone = "${var.aws_region}a"
  default_for_az    = true
}

resource "aws_security_group" "builder" {
  name_prefix = "builder-"
  description = "SSH and application access from the operator"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "SSH"
    protocol    = "tcp"
    from_port   = 22
    to_port     = 22
    cidr_blocks = [var.allowed_ipv4_cidr]
  }

  ingress {
    description = "Infrastructure API"
    protocol    = "tcp"
    from_port   = 5000
    to_port     = 5000
    cidr_blocks = [var.allowed_ipv4_cidr]
  }

  egress {
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "builder" }
}
