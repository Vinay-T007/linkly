terraform {
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 6.0" }
  }
  backend "s3" {
    key          = "app/terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true
  }
}
provider "aws" {
  region = "us-east-1"
  default_tags { tags = { Project = "linkly" } }
}

variable "my_ip" { type = string }
variable "control_ip" { type = string }
variable "public_key" { type = string }

data "aws_vpc" "main" {
  tags = { Name = "linkly" }
}
data "aws_subnet" "public" {
  for_each = toset(["a", "b"])
  vpc_id   = data.aws_vpc.main.id
  tags     = { Name = "linkly-public-${each.key}" }
}

resource "aws_security_group" "alb" {
  name   = "linkly-alb"
  vpc_id = data.aws_vpc.main.id
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [var.my_ip, var.control_ip]
  }
  egress {
    from_port   = 8000
    to_port     = 8000
    protocol    = "tcp"
    cidr_blocks = [data.aws_vpc.main.cidr_block]
  }
}
resource "aws_security_group" "app" {
  name   = "linkly-app"
  vpc_id = data.aws_vpc.main.id
  ingress {
    from_port       = 8000
    to_port         = 8000
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.control_ip]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_key_pair" "app" {
  key_name   = "linkly-app"
  public_key = var.public_key
}
resource "aws_instance" "app" {
  ami                         = data.aws_ami.al2023.id
  instance_type               = "t3.small"
  subnet_id                   = data.aws_subnet.public["a"].id
  vpc_security_group_ids      = [aws_security_group.app.id]
  key_name                    = aws_key_pair.app.key_name
  associate_public_ip_address = true
  metadata_options { http_tokens = "required" }
  root_block_device { encrypted = true }
  tags = { Name = "linkly-app" }
  lifecycle { ignore_changes = [ami] }
}

resource "aws_lb" "app" {
  name            = "linkly"
  subnets         = [for s in data.aws_subnet.public : s.id]
  security_groups = [aws_security_group.alb.id]
}
resource "aws_lb_target_group" "app" {
  name     = "linkly"
  port     = 8000
  protocol = "HTTP"
  vpc_id   = data.aws_vpc.main.id
  health_check { path = "/readyz" }
}
resource "aws_lb_target_group_attachment" "app" {
  target_group_arn = aws_lb_target_group.app.arn
  target_id        = aws_instance.app.id
}
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.app.arn
  port              = 80
  protocol          = "HTTP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}

output "app_ip" { value = aws_instance.app.public_ip }
output "url" { value = "http://${aws_lb.app.dns_name}" }

data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}
