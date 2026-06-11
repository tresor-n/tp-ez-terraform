terraform {
    
  # Backend configuration for state storage
  # Uncomment and configure for remote state if needed
  # backend "s3" {
  #  bucket = "tp-ez-terraform-state"
  #  key    = "tp-ez/terraform.tfstate"
  #  region = "us-east-1"
  # }
}
# Re-export the VPC ID as an output accessible to Jenkins
output "deployed_vpc_id" {
  value       = aws_vpc.main.id
  description = "VPC ID created by this deployment"
}

output "deployed_admin_ip" {
  value       = aws_instance.admin.public_ip
  description = "Admin machine public IP"
}

output "deployed_rp_ip" {
  value       = aws_instance.reverse_proxy.public_ip
  description = "Reverse Proxy public IP - Application entrypoint"
}

