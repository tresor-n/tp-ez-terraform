terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}


# DATA SOURCES


data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

data "aws_availability_zones" "available" {
  state = "available"
}

# VPC

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

# INTERNET GATEWAY

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}

# SUBNETS


# Public Subnet (Admin + Reverse Proxy)
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.${var.vpc_second_octet}.1.0/24"
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-public-subnet"
  }
}

# Private Subnet AZ-A
resource "aws_subnet" "private_a" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.${var.vpc_second_octet}.2.0/24"
  availability_zone = data.aws_availability_zones.available.names[0]

  tags = {
    Name = "${var.project_name}-private-subnet-a"
  }
}

# Private Subnet AZ-B
resource "aws_subnet" "private_b" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.${var.vpc_second_octet}.3.0/24"
  availability_zone = data.aws_availability_zones.available.names[1]

  tags = {
    Name = "${var.project_name}-private-subnet-b"
  }
}

# Private Subnet AZ-C
resource "aws_subnet" "private_c" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.${var.vpc_second_octet}.4.0/24"
  availability_zone = data.aws_availability_zones.available.names[2]

  tags = {
    Name = "${var.project_name}-private-subnet-c"
  }
}

# NAT GATEWAY (for private subnets to access internet)


resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "${var.project_name}-nat-eip"
  }
}

resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public.id

  tags = {
    Name = "${var.project_name}-nat-gw"
  }

  depends_on = [aws_internet_gateway.igw]
}

# ROUTE TABLES


# Public Route Table
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "${var.project_name}-public-rt"
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# Private Route Table (via NAT)
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat.id
  }

  tags = {
    Name = "${var.project_name}-private-rt"
  }
}

resource "aws_route_table_association" "private_a" {
  subnet_id      = aws_subnet.private_a.id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "private_b" {
  subnet_id      = aws_subnet.private_b.id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "private_c" {
  subnet_id      = aws_subnet.private_c.id
  route_table_id = aws_route_table.private.id
}

# SECURITY GROUPS

# Security Group - Admin Machine
resource "aws_security_group" "admin_sg" {
  name        = "${var.project_name}-admin-sg"
  description = "Security group for Admin Machine"
  vpc_id      = aws_vpc.main.id

  # SSH from internet (admin access)
  ingress {
    description = "SSH from internet"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-admin-sg"
  }
}

# Security Group - Reverse Proxy
resource "aws_security_group" "rp_sg" {
  name        = "${var.project_name}-rp-sg"
  description = "Security group for Reverse Proxy"
  vpc_id      = aws_vpc.main.id

  # HTTP from internet
  ingress {
    description = "HTTP from internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # SSH from Admin Machine
  ingress {
    description     = "SSH from Admin Machine"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.admin_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-rp-sg"
  }
}

# Security Group - Web Servers
resource "aws_security_group" "web_sg" {
  name        = "${var.project_name}-web-sg"
  description = "Security group for Web Servers"
  vpc_id      = aws_vpc.main.id

  # HTTP from Reverse Proxy only
  ingress {
    description     = "HTTP from Reverse Proxy"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.rp_sg.id]
  }

  # SSH from Admin Machine
  ingress {
    description     = "SSH from Admin Machine"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.admin_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-web-sg"
  }
}

# KEY PAIRS


resource "aws_key_pair" "internal" {
  key_name   = "${var.project_name}-internal-key"
  public_key = tls_private_key.internal.public_key_openssh

  tags = {
    Name = "${var.project_name}-internal-key"
  }
}

resource "tls_private_key" "internal" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# Save internal private key locally
resource "local_file" "internal_private_key" {
  content         = tls_private_key.internal.private_key_pem
  filename        = "${path.module}/internal_key.pem"
  file_permission = "0600"
}

# EC2 INSTANCES - WEB SERVERS
resource "aws_instance" "web_a" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.private_a.id
  vpc_security_group_ids = [aws_security_group.web_sg.id]
  key_name               = aws_key_pair.internal.key_name

  tags = {
    Name = "${var.project_name}-web-a"
    Role = "webserver"
  }
}

resource "aws_instance" "web_b" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.private_b.id
  vpc_security_group_ids = [aws_security_group.web_sg.id]
  key_name               = aws_key_pair.internal.key_name

  tags = {
    Name = "${var.project_name}-web-b"
    Role = "webserver"
  }
}

resource "aws_instance" "web_c" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.private_c.id
  vpc_security_group_ids = [aws_security_group.web_sg.id]
  key_name               = aws_key_pair.internal.key_name

  tags = {
    Name = "${var.project_name}-web-c"
    Role = "webserver"
  }
}


# EC2 INSTANCE - REVERSE PROXY

resource "aws_instance" "reverse_proxy" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.rp_sg.id]
  key_name               = aws_key_pair.internal.key_name

  tags = {
    Name = "${var.project_name}-reverse-proxy"
    Role = "reverse-proxy"
  }

  depends_on = [aws_instance.web_a, aws_instance.web_b, aws_instance.web_c]
}

# EC2 INSTANCE - ADMIN MACHINE

resource "aws_instance" "admin" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.admin_sg.id]
  key_name               = var.admin_key_name  

# Uses "vockey" key pair

  tags = {
    Name = "${var.project_name}-admin"
    Role = "admin"
  }
}
