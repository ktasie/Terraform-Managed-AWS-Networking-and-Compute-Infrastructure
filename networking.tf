resource "aws_vpc" "main" {
  # Configuration
  cidr_block = var.vpc_cidr

  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(
    local.common_tags,
    { Name = "${local.project_name}-vpc" }
  )

  lifecycle {
    precondition {
      condition     = (length(data.aws_availability_zones.available.names) >= var.availability_zone_count)
      error_message = "Not enough availability zones in the selected AWS region"
    }
  }
}

# Public subnet
resource "aws_subnet" "public" {

  for_each = local.public_subnet_cidrs

  vpc_id                  = aws_vpc.main.id
  cidr_block              = each.value
  availability_zone       = each.key
  map_public_ip_on_launch = true

  tags = merge(
    local.common_tags,
    {
      Name = "${local.project_name}-public-${each.key}"
      Type = "Public"
    }
  )

}

# Private subnet
resource "aws_subnet" "private" {

  for_each = local.private_subnet_cidrs

  vpc_id                  = aws_vpc.main.id
  cidr_block              = each.value
  availability_zone       = each.key
  map_public_ip_on_launch = false

  tags = merge(
    local.common_tags,
    {
      Name = "${local.project_name}-private-${each.key}"
      Type = "Private"
    }
  )

}