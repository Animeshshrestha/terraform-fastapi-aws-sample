output "ec2_public_ip" {
  value       = aws_instance.fastapi_server.public_ip
  description = "Public IP of the EC2 instance"
}

output "ec2_private_key_path" {
  value       = local_file.private_key.filename
  description = "Path to the generated SSH private key"
}
