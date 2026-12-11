output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "eks_cluster_name" {
  description = "EKS Cluster Name"
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "EKS Cluster Endpoint"
  value       = module.eks.cluster_endpoint
}

output "ecr_repository_urls" {
  description = "ECR Repository URLs for all 11 microservices"
  value       = module.ecr.repository_urls
}

output "lab_role_arn" {
  description = "Pre-existing AWS Academy LabRole ARN used by EKS Cluster and Node Group"
  value       = var.lab_role_arn
}

output "configure_kubectl_command" {
  description = "Command to update local kubeconfig"
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name}"
}
