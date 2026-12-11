# Public subnets only, no NAT gateway (ADR-005): a NAT gateway alone would be
# ~32 €/month, more than everything else in the lab together. Render tasks get
# a public IP for outbound traffic and accept no inbound connections at all.

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, 2)
}

resource "aws_vpc" "lab" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "cloud-platform-lab" }
}

resource "aws_internet_gateway" "lab" {
  vpc_id = aws_vpc.lab.id

  tags = { Name = "cloud-platform-lab" }
}

resource "aws_subnet" "public" {
  for_each = { for i, az in local.azs : az => i }

  vpc_id            = aws_vpc.lab.id
  availability_zone = each.key
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, each.value) # 10.20.0.0/24, 10.20.1.0/24

  tags = { Name = "public-${each.key}" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.lab.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.lab.id
  }

  tags = { Name = "public" }
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

# Free: S3 traffic from the tasks stays inside AWS instead of going out
# through the internet gateway.
resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.lab.id
  service_name      = "com.amazonaws.${var.region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.public.id]

  tags = { Name = "s3" }
}

# The default security group allows all traffic between its members.
# Take it over and leave it empty so nothing can use it by accident.
resource "aws_default_security_group" "default" {
  vpc_id = aws_vpc.lab.id
}

# Render tasks: no inbound rules at all, outbound HTTPS only
# (ECR, S3, CloudWatch Logs, Google Fonts).
resource "aws_security_group" "render" {
  name        = "render-tasks"
  description = "Render tasks: no inbound, HTTPS outbound only"
  vpc_id      = aws_vpc.lab.id

  tags = { Name = "render-tasks" }
}

resource "aws_vpc_security_group_egress_rule" "render_https" {
  security_group_id = aws_security_group.render.id
  description       = "HTTPS to AWS APIs and Google Fonts"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}
