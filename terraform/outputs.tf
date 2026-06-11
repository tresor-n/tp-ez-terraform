output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "admin_public_ip" {
  description = "Admin Machine Public IP"
  value       = aws_instance.admin.public_ip
}

output "reverse_proxy_public_ip" {
  description = "Reverse Proxy Public IP - Access web application here"
  value       = aws_instance.reverse_proxy.public_ip
}

output "web_server_ips" {
  description = "Private IPs of Web Servers"
  value = {
    web_a = aws_instance.web_a.private_ip
    web_b = aws_instance.web_b.private_ip
    web_c = aws_instance.web_c.private_ip
  }
}

output "internal_key_path" {
  description = "Path to the internal private key (for SSH to web servers via Admin)"
  value       = local_file.internal_private_key.filename
}
