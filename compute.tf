resource "aws_key_pair" "deployment" {
  # Your implementation
  key_name   = "${local.project_name}-key"
  public_key = file(pathexpand("~/.ssh/ansible.pub"))
}

resource "aws_instance" "ubuntu" {
  # Your implementation
  ami                         = data.aws_ami.ubuntu_2404.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public[local.selected_azs[0]].id
  vpc_security_group_ids      = [aws_security_group.sg.id]
  key_name                    = aws_key_pair.deployment.key_name
  associate_public_ip_address = true

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    delete_on_termination = true
    volume_size           = 8
    volume_type           = "gp3"
    encrypted             = true
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.project_name}-ubuntu"
    }
  )
}