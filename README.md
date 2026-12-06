# DevOps Project – Terraform Infrastructure

Terraform provisions an AWS EC2 instance named `builder` for the DevOps course. The instance runs Ubuntu 24.04 in the Stockholm region (`eu-north-1`), with Docker Engine and Docker Compose installed automatically using cloud-init.

## Infrastructure

- Existing default VPC and default subnet in availability zone `eu-north-1a`, read through Terraform data sources.
- The existing subnet must have a route to an Internet Gateway. Terraform does not create or modify the VPC, subnet, gateway or route table.
- Security Group allowing SSH (TCP 22) and the application port (TCP 5000) only from the operator's public IPv4 address (`/32`). Outbound traffic is allowed.
- EC2 instance (`t3.micro` by default) with a public IPv4 address, an encrypted `gp3` root volume and IMDSv2 required.
- SSH authentication using a locally generated key pair.
- Automatic Docker installation and verification during `terraform apply`.

Port 5000 is reserved for the application; Terraform does not deploy the application itself.

## Repository Structure

```text
.
├── main.tf                    # EC2, AMI lookup, SSH key and Docker verification
├── network.tf                 # Existing VPC/subnet lookup and security group
├── providers.tf               # AWS provider configuration
├── versions.tf                # Terraform and provider version requirements
├── variables.tf               # Input variables
├── outputs.tf                 # Instance IP, security group ID and SSH key path
├── terraform.tfvars.example   # Example configuration
├── scripts/
│   └── install-docker.sh      # Cloud-init installation script
├── .terraform.lock.hcl        # Provider dependency lock file
├── .gitignore                 # Excluded local and sensitive files
└── README.md
```

## Prerequisites

- Terraform 1.5 or later (below 2.0).
- AWS credentials with permissions to manage EC2 instances, key pairs and security groups, describe the existing VPC/subnet, and read the Ubuntu AMI parameter from AWS Systems Manager (SSM).
- OpenSSH client and AWS CLI (for the optional network and security group checks).
- An existing default VPC and default public subnet in `eu-north-1a` with working internet routing. The configured instance type must be offered in that zone. If the region changes, the lookup selects the new region's `a` availability zone; verify that its default subnet and the instance type are available.
- PowerShell and access to the internet.

## Deployment

Run the following commands from the repository directory in PowerShell.

### 1. Prepare an SSH key

If the key does not already exist, generate it locally:

```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE/.ssh" | Out-Null
ssh-keygen -t ed25519 -f "$env:USERPROFILE/.ssh/devops-builder"
```

Keep the private key outside the repository. If it is protected by a passphrase, load it into the SSH agent before deployment.

### 2. Configure variables

If `terraform.tfvars` does not already exist, create it from the example:

```powershell
Copy-Item terraform.tfvars.example terraform.tfvars
Invoke-RestMethod https://checkip.amazonaws.com
```

Edit `terraform.tfvars` and set your actual public IPv4 address with the `/32` suffix. The following address is only a placeholder:

```hcl
aws_region           = "eu-north-1"
instance_type        = "t3.micro"
allowed_ipv4_cidr    = "203.0.113.10/32"
ssh_private_key_path = "~/.ssh/devops-builder"
```

The private key and its corresponding `.pub` file must both exist locally.

### 3. Check the existing network (optional AWS CLI checks)

```powershell
aws ec2 describe-vpcs --region eu-north-1 --filters Name=is-default,Values=true
aws ec2 describe-subnets --region eu-north-1 --filters Name=default-for-az,Values=true Name=availability-zone,Values=eu-north-1a
```

Check that the selected default subnet is public (its effective route table has a default IPv4 route to an attached Internet Gateway) and that your source IP is current. These checks do not create resources.

### 4. Initialize, validate and plan

```powershell
terraform init
terraform fmt -check
terraform validate
terraform plan -out=tfplan
terraform show tfplan
```

Review the plan before proceeding. A fresh deployment of this configuration is expected to add four managed resources, including the Docker verification resource.

### 5. Apply

```powershell
terraform apply tfplan
```

Terraform creates the key pair, security group and EC2 instance in the existing network, waits for cloud-init over SSH and verifies Docker and Docker Compose. Applying the saved plan creates real AWS resources without another approval prompt and may incur charges.

## Verification

Connect to the EC2 instance using the Terraform outputs:

```powershell
$builderIp = terraform output -raw builder_public_ip
$keyPath = terraform output -raw ssh_private_key_path
ssh -i "$keyPath" "ubuntu@$builderIp"
```

On the EC2 instance, verify the installation:

```bash
cloud-init status --long
docker --version
docker compose version
docker run --rm hello-world
```

A successful `Hello from Docker!` message confirms that Docker can pull an image and run a container.

To inspect the security group, exit the SSH session and run locally:

```powershell
$groupId = terraform output -raw security_group_id
aws ec2 describe-security-groups --region eu-north-1 --group-ids $groupId --query 'SecurityGroups[0].IpPermissions'
```

Verify that both inbound rules are restricted to your configured `/32`. If you deploy to a different AWS region, update the CLI region accordingly.

If cloud-init fails, inspect `/var/log/cloud-init-output.log` on the instance.

## Cleanup

When the lab is complete, review the destruction plan and remove the infrastructure to avoid ongoing charges:

```powershell
terraform plan -destroy
terraform destroy
terraform state list
```

Confirm the destroy operation only after reviewing the proposed deletions. The final command should return no managed resources after successful cleanup. The Terraform source files and the existing default VPC and subnet remain available for redeployment.

## Security and Version Control

- Commit the Terraform source, example variables, installation script and `.terraform.lock.hcl`.
- Do not commit private SSH keys, AWS credentials, `terraform.tfvars`, state files, saved plans or the `.terraform/` directory.
- The SSH private key path output is marked sensitive (hidden in normal CLI output, not encrypted by this setting). The private key contents are never read by Terraform.
- Keep the state and saved plans secure because they can contain sensitive information.
- SSH verification uses trust on first use (`accept-new`) with an instance-specific host key alias.
- The Ubuntu AMI is obtained dynamically from SSM; a newer AMI or a change to user data may cause instance replacement in a later plan.
