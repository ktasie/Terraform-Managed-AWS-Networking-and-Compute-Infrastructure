output "vpc_id" {
  value = aws_vpc.main.id
}

output "public_subnet_ids" {
  value = {
    for az, subnet in aws_subnet.public : az => subnet.id
  }
}

output "private_subnet_ids" {
  value = {
    for az, subnet in aws_subnet.private : az => subnet.id
  }
}

output "instance_id" {
  value = aws_instance.ubuntu.id
}

output "instance_public_ip" {
  value = aws_instance.ubuntu.public_ip
}

output "instance_private_ip" {
  value = aws_instance.ubuntu.private_ip
}

output "ami_id" {
  value = data.aws_ami.ubuntu_2404.id
}