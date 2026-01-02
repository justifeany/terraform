# outputs.tf
output "vpc_id" {
  description = "The ID of the VPC"
  value       = aws_vpc.main.id
}

output "subnet_ids" {
  description = "The IDs of the subnets"
  value = {
    az_a = aws_subnet.subnet_az_a.id
    az_b = aws_subnet.subnet_az_b.id
    az_c = aws_subnet.subnet_az_c.id
  }
}

output "ec2_security_group_id" {
  description = "The ID of the EC2 security group"
  value       = aws_security_group.instance.id
}

output "alb_security_group_id" {
  description = "The ID of the ALB security group"
  value       = aws_security_group.lb-sg.id
}

output "alb_dns_name" {
  description = "The DNS name of the load balancer"
  value       = aws_lb.app-lb.dns_name
}

output "target_group_arn" {
  description = "The ARN of the Target Group"
  value       = aws_lb_target_group.app-tg.arn
}

output "autoscaling_group_name" {
  description = "The name of the Auto Scaling Group"
  value       = aws_autoscaling_group.asg-app.name
}
