# Terraform-Managed AWS Networking and Compute Infrastructure

Automated provisioning of a multi-AZ AWS network environment, including VPC networking, public and private subnets, routing, security controls and Ubuntu EC2 compute.

This repository demonstrates practical Infrastructure as Code (IaC): configurable inputs, data sources, local values, CIDR calculations, resource iteration, network routing, security-group rules, outputs, and deployment verification.

> **Architecture scope:** The infrastructure provisions a multi-AZ VPC network with public and private subnets across two Availability Zones. The current implementation deploys a single Ubuntu EC2 instance in the first selected public subnet. Private subnets are provisioned with isolated routing, while remote state management, workload-level high availability and automated CI/CD are reserved for subsequent development.

## Architecture

```mermaid
flowchart TB
    Internet((Internet))

    subgraph AWS["AWS account · eu-west-2"]
      subgraph VPC["VPC · 10.0.0.0/16"]
        IGW["Internet Gateway"]
        PublicRT["Public route table\n0.0.0.0/0 → Internet Gateway"]
        PrivateRT["Private route table\nVPC-local route only"]
        SG["EC2 security group\nSSH TCP/22 from admin /32\nAll IPv4 egress"]

        subgraph AZA["Selected Availability Zone 1"]
          PubA["Public subnet\n10.0.0.0/24"]
          EC2["Ubuntu 24.04 EC2\nt3.micro · 8 GB encrypted gp3"]
          PrivA["Private subnet\n10.0.2.0/24"]
        end

        subgraph AZB["Selected Availability Zone 2"]
          PubB["Public subnet\n10.0.1.0/24"]
          PrivB["Private subnet\n10.0.3.0/24"]
        end
      end
    end

    Internet <--> IGW
    IGW --> PublicRT
    PublicRT --> PubA
    PublicRT --> PubB
    PrivateRT --> PrivA
    PrivateRT --> PrivB
    PubA --> EC2
    SG -. controls .-> EC2
```

### Network design

| Component          | Configuration                          | Purpose                                              |
| ------------------ | -------------------------------------- | ---------------------------------------------------- |
| VPC                | `10.0.0.0/16`                          | Isolated AWS network                                 |
| Availability Zones | 2, discovered in the configured region | Spread subnet resources across AZs                   |
| Public subnets     | `10.0.0.0/24`, `10.0.1.0/24`           | Subnets with a route to the Internet Gateway         |
| Private subnets    | `10.0.2.0/24`, `10.0.3.0/24`           | Subnets without a general internet route             |
| Internet Gateway   | 1                                      | VPC internet connectivity for public routing         |
| Route tables       | 1 public, 1 private                    | Separate public and private subnet routing           |
| EC2                | 1 Ubuntu 24.04 instance                | Compute deployed in the first selected public subnet |

The private route table has no NAT Gateway or default internet route. Private subnets retain their VPC-local route, but workloads in them do not have general outbound internet connectivity in this design.

## What Terraform provisions

The current configuration provisions **17 managed AWS resources**:

- 1 VPC
- 4 subnets (2 public and 2 private)
- 1 Internet Gateway
- 2 route tables
- 4 route table associations
- 1 security group and 2 separately managed security-group rules
- 1 EC2 key pair
- 1 Ubuntu EC2 instance

It also reads three existing AWS data sources; data sources are lookups and do not create resources:

| Data source              | Use                                                                                 |
| ------------------------ | ----------------------------------------------------------------------------------- |
| `aws_caller_identity`    | Reads the identity/account Terraform is using                                       |
| `aws_availability_zones` | Discovers available AZs in the selected region                                      |
| `aws_ami`                | Finds the most recent matching Ubuntu 24.04 AMI owned by Canonical (`099720109477`) |

The AMI lookup filters for the Ubuntu Noble 24.04 AMD64 server image, HVM virtualisation, and EBS root storage.

## Terraform practices demonstrated

- **Provider and version constraints:** Declare the Terraform and AWS provider requirements.
- **Input variables and validation:** Configure the AWS region, VPC CIDR, AZ count, administrator SSH CIDR, and EC2 instance type.
- **Data sources:** Discover account identity, Availability Zones, and the Ubuntu AMI instead of hardcoding those lookups.
- **Local values:** Centralise project naming, common tags, AZ selection, and subnet CIDR calculations.
- **CIDR calculation:** Use `cidrsubnet()` to derive non-overlapping subnet ranges from the VPC CIDR.
- **`for_each`:** Create subnet resources and route-table associations from maps rather than duplicating resource blocks.
- **Resource dependencies:** Reference resource attributes so Terraform can build the dependency graph.
- **Outputs:** Expose useful identifiers and IP addresses after deployment.
- **Terraform state:** Track the resources managed by the configuration.

## Repository structure

```text
terraform-aws-network-foundation/
├── versions.tf                  # Terraform and provider version requirements
├── providers.tf                 # AWS provider configuration
├── variables.tf                 # Configurable inputs and validation
├── data.tf                      # AWS identity, AZ, and AMI data sources
├── locals.tf                    # Naming, tags, AZ selection, and CIDR maps
├── networking.tf                # VPC and public/private subnets
├── routing.tf                   # Internet Gateway, route tables, associations
├── security.tf                  # EC2 security group and rules
├── compute.tf                   # EC2 key pair and Ubuntu instance
├── outputs.tf                   # Useful deployment outputs
├── terraform.tfvars.example     # Example input values (if included)
├── .gitignore                   # Excludes local state and sensitive files
├── .terraform.lock.hcl          # Locked provider selections and checksums
└── README.md
```

The lock file should be committed to version control. The `.terraform/` directory, state files, real `.tfvars` files, local plan files, and private SSH keys should not be committed.

## Prerequisites

- An AWS account and an IAM identity with permissions to manage the VPC, subnet, route, security-group, EC2, and key-pair resources used by this project.
- Terraform CLI (version `1.6.0` or later, subject to the constraint in `versions.tf`).
- Git.
- An SSH key pair available locally. Terraform registers the **public** key with AWS; the matching private key must remain on your workstation.
- AWS credentials configured through a method supported by the Terraform AWS provider, such as environment variables, a shared credentials file/profile, an IAM role, or federation.

The AWS CLI is optional. It is useful for independent inspection and troubleshooting, but Terraform can authenticate through its supported credential chain without the CLI being installed.

## Configuration

The main inputs are:

| Variable                  | Default       | Description                                                    |
| ------------------------- | ------------- | -------------------------------------------------------------- |
| `aws_region`              | `eu-west-2`   | AWS region for the deployment                                  |
| `vpc_cidr`                | `10.0.0.0/16` | VPC IPv4 CIDR block                                            |
| `availability_zone_count` | `2`           | Number of AZs to select                                        |
| `admin_cidr`              | Required      | Administrator public IPv4 address in `/32` CIDR format for SSH |
| `instance_type`           | `t3.micro`    | EC2 instance type                                              |

Create a local `terraform.tfvars` file (do not commit it) or provide values using Terraform CLI options. For example:

```hcl
aws_region              = "eu-west-2"
vpc_cidr                = "10.0.0.0/16"
availability_zone_count = 2
admin_cidr              = "20.10.13.110/32"
instance_type           = "t3.micro"
```

`20.10.13.110/32` is a documentation-only example address from a reserved range. Replace it with your own current public IPv4 address followed by `/32` before deployment. Do not publish your real administrator IP unnecessarily.

### SSH key configuration

The `aws_key_pair` resource reads a public key from a local file using Terraform's `file()` and `pathexpand()` functions. Check the path configured in `compute.tf` and change it to the location of your own `.pub` file if needed. Keep the corresponding private key on your workstation and never commit it to the repository.

## Deploy

Clone the repository and enter its directory:

```bash
git clone https://github.com/ktasie/Terraform-Managed-AWS-Networking-and-Compute-Infrastructure
cd Terraform-Managed-AWS-Networking-and-Compute-Infrastructure
```

Configure AWS authentication and create your local `terraform.tfvars` file as described above. Then run:

```bash
# Install the required provider and initialise the working directory
terraform init

# Format and validate the configuration
terraform fmt -check -recursive
terraform validate

# Review the proposed infrastructure changes
terraform plan

# Create the infrastructure after reviewing the plan
terraform apply
```

Review the plan carefully before confirming `terraform apply`. The expected deployment includes the VPC, four subnets, routing resources, security group, key pair, and one EC2 instance.

## Verify the deployment

After a successful apply, inspect the outputs and Terraform state:

```bash
terraform output
terraform state list
```

The outputs include the VPC ID, public and private subnet IDs, instance ID, public and private IP addresses, and selected AMI ID.

Connect to the instance using the private key matching the public key registered by Terraform. Replace the example private-key path if your key is stored elsewhere:

```bash
ssh -i ~/.ssh/<your-private-key> ubuntu@$(terraform output -raw instance_public_ip)
```

The default SSH username for the selected Ubuntu Server image is `ubuntu`. SSH ingress is restricted to the `admin_cidr` value configured for the deployment. If your public IP changes, update `admin_cidr` and apply the resulting security-group change.

## Security considerations

- SSH access is restricted to a single administrator IPv4 address using a `/32` CIDR; SSH should not be exposed to `0.0.0.0/0`.
- The EC2 instance requires IMDSv2 session tokens (`http_tokens = "required"`).
- The root EBS volume is configured as an encrypted 8 GB `gp3` volume and is deleted when the instance is terminated.
- The private SSH key remains local. Only its corresponding public key is registered with AWS.
- The security group allows all outbound IPv4 traffic in this initial implementation. This is convenient for a general-purpose Ubuntu instance but can be tightened for more restrictive workloads.
- The private subnets have no NAT Gateway and no general internet egress route.
- Terraform state can contain sensitive infrastructure details. It is kept out of Git by `.gitignore`; protect local state files and back them up securely.
- Do not commit AWS credentials, real `terraform.tfvars` files, private keys, or saved plan files.

## Cost considerations

This project intentionally avoids a NAT Gateway to keep the initial deployment simpler and reduce ongoing cost. However, deployed resources can still incur charges, including:

- EC2 instance runtime
- EBS volume storage
- Public IPv4 address usage
- Other region- or account-specific charges that may apply

AWS pricing and Free Tier eligibility depend on the account, region, and current AWS terms. Check the AWS pricing pages and your billing console before deployment. Stop or, preferably, destroy the resources when they are no longer needed.

## Clean up

When finished, review and run:

```bash
terraform destroy
```

Terraform will show the resources it intends to remove and ask for confirmation. Review that plan before entering `yes`. The command removes resources managed by this Terraform state; it does not remove the local Terraform configuration or your local SSH key files.

## Current limitations and future improvements

This is a deliberately focused first version. It does not currently include:

- An application load balancer or Auto Scaling group
- Multiple EC2 instances or compute-level high availability
- NAT Gateway or controlled private-subnet internet egress
- A remote Terraform backend or team state locking
- A GitHub Actions deployment pipeline
- A full reusable module structure

Potential next steps are to introduce an S3 remote backend with the appropriate state-locking approach, refactor repeated infrastructure into modules where that improves maintainability, and add GitHub Actions workflows for formatting, validation, planning, and controlled deployment. GitHub Actions can authenticate to AWS through OIDC rather than storing long-lived AWS access keys.

## Validation performed

The configuration was formatted and validated with Terraform, and an AWS plan was reviewed before deployment. The infrastructure was subsequently applied, Terraform outputs and managed state were inspected, and SSH connectivity to the Ubuntu instance was tested. Deployment-specific identifiers and IP addresses are intentionally not published here.

---

**Built with:** Terraform · AWS VPC · EC2 · IAM-based AWS authentication · Ubuntu 24.04
