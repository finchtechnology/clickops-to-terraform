output "vpc_id" {
  description = "ID of the VPC."
  value       = module.network.vpc_id
}

output "instance_id" {
  description = "ID of the app instance."
  value       = aws_instance.app.id
}

output "security_group_id" {
  description = "ID of the app security group."
  value       = aws_security_group.app.id
}

output "bucket_name" {
  description = "Name of the data bucket."
  value       = module.data_bucket.bucket_id
}

output "flow_log_group_name" {
  description = "CloudWatch Logs group that receives the VPC flow logs."
  value       = module.network.flow_log_group_name
}
