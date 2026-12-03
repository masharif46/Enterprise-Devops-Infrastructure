data "aws_ssm_parameter" "al2023" {
  count = var.enable_ansible_host ? 1 : 0
  name  = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}
resource "aws_security_group" "ansible" {
  count       = var.enable_ansible_host ? 1 : 0
  name        = "${var.name}-ansible-ssh"
  description = "SSH restricted to a single trusted public IP"
  vpc_id      = aws_vpc.lab.id
  ingress {
    description = "Authorized administrator"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ansible_ssh_cidr]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  lifecycle {
    precondition {
      condition     = can(cidrnetmask(var.ansible_ssh_cidr)) && endswith(var.ansible_ssh_cidr, "/32") && var.ansible_key_name != ""
      error_message = "Ansible host requires a valid /32 CIDR and an existing regional key pair."
    }
  }
}
resource "aws_instance" "ansible" {
  count                       = var.enable_ansible_host ? 1 : 0
  ami                         = data.aws_ssm_parameter.al2023[0].value
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.public[0].id
  vpc_security_group_ids      = [aws_security_group.ansible[0].id]
  associate_public_ip_address = true
  key_name                    = var.ansible_key_name
  metadata_options {
    http_tokens = "required"
  }
  root_block_device {
    encrypted   = true
    volume_type = "gp3"
    volume_size = 12
  }
  tags = { Name = "${var.name}-ansible" }
}
