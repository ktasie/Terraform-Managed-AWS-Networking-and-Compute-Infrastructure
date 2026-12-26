variable "aws_region" {
  type        = string
  default     = "eu-west-2"
  description = "Provide an AWS region to use for deployment"
}

variable "vpc_cidr" {
  type        = string
  default     = "10.0.0.0/16"
  description = "Provide a VPC cidr block (ipv4)"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "Please provide a valid ipv4 cidr block"
  }
}

variable "availability_zone_count" {
  type        = number
  default     = 2
  description = "Provide an AZ count (minimum of 2)"

  validation {
    condition = (
      var.availability_zone_count >= 2 &&
      var.availability_zone_count == floor(var.availability_zone_count)
    )
    error_message = "Please provide atleast 2 AZs. Ensure they are whole numbers."
  }

}

variable "admin_cidr" {
  type        = string
  description = "Provide your public IPv4 address with a /32 prefix for SSH access."
  validation {
    condition     = can(cidrnetmask(var.admin_cidr)) && endswith(var.admin_cidr, "/32")
    error_message = "Provide a valid IPv4 address in /32 CIDR format, e.g. 203.0.113.10/32."
  }
}

variable "instance_type" {
  type        = string
  default     = "t3.micro"
  description = "Provide ec2 instance type"
}