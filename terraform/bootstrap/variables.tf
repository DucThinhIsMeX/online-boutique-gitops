variable "aws_region" {
  description = "AWS region for Terraform remote state resources"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project prefix for naming state bucket and lock table"
  type        = string
  default     = "online-boutique"
}

variable "state_bucket_name" {
  description = "S3 bucket name for Terraform state"
  type        = string
  default     = "online-boutique-tfstate-302913438297-us-east-1"
}

variable "lock_table_name" {
  description = "DynamoDB table name for Terraform state locking"
  type        = string
  default     = "online-boutique-tfstate-lock"
}
