output "ec2_public_ip" {
  value = aws_instance.web.public_ip
}

output "web_app_url" {
  value = "http://${aws_instance.web.public_ip}:5000"
}