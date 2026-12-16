output "ec2_public_ip" {
  description = "Public IP address of the EC2 application server"
  value       = aws_instance.app_server.public_ip
}

output "app_url" {
  description = "HTTP URL for the Resume Ranker web platform"
  value       = "http://${aws_instance.app_server.public_ip}"
}

output "s3_bucket_name" {
  description = "Amazon S3 bucket storing candidate resumes"
  value       = aws_s3_bucket.resumes.bucket
}

output "rds_endpoint" {
  description = "Amazon RDS PostgreSQL endpoint"
  value       = aws_db_instance.postgres.endpoint
}

output "cloudwatch_log_group" {
  description = "Amazon CloudWatch Log Group name"
  value       = aws_cloudwatch_log_group.app_logs.name
}
