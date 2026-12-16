variable "aws_region" {
  description = "AWS region for EC2, S3, RDS, and CloudWatch"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Resource naming prefix"
  type        = string
  default     = "resume-ranker"
}

variable "ec2_instance_type" {
  description = "EC2 instance size for the FastAPI + React host"
  type        = string
  default     = "t3.small"
}

variable "ec2_key_name" {
  description = "Optional existing EC2 SSH key pair name"
  type        = string
  default     = ""
}

variable "allowed_ssh_cidr" {
  description = "CIDR allowed for SSH (port 22) access to EC2"
  type        = string
  default     = "0.0.0.0/0"
}

variable "db_name" {
  description = "PostgreSQL database name in Amazon RDS"
  type        = string
  default     = "resumeranker"
}

variable "db_username" {
  description = "Master username for Amazon RDS PostgreSQL"
  type        = string
  default     = "postgres"
}

variable "db_password" {
  description = "Master password for Amazon RDS PostgreSQL"
  type        = string
  sensitive   = true
}

variable "db_instance_class" {
  description = "Amazon RDS PostgreSQL instance class"
  type        = string
  default     = "db.t3.micro"
}
