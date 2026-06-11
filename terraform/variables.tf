
variable "aws_region" {
  description = "AWS Region"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
  default     = "tp-ez"
}

variable "vpc_cidr" {
  description = "VPC CIDR block"
  type        = string
  default     = "10.0.0.0/16"
}

variable "vpc_second_octet" {
  description = "Second octet of the VPC CIDR (e.g. 0 for 10.0.x.x)"
  type        = number
  default     = 0
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t2.micro"
}

variable "admin_key_name" {
  description = "Name of the existing AWS key pair for the Admin Machine (vockey)"
  type        = string
  default     = "vockey"
}
