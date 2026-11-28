output "alb_url" {
  description = "URL publique de l'application."
  value       = "http://${module.load_balancer.alb_dns_name}"
}

output "vpc_id" {
  description = "ID du VPC."
  value       = module.network.vpc_id
}

output "availability_zones" {
  description = "Zones de disponibilité utilisées."
  value       = local.azs
}

output "asg_name" {
  description = "Nom de l'Auto Scaling Group."
  value       = module.compute.asg_name
}

output "target_group_arn" {
  description = "ARN du Target Group."
  value       = module.load_balancer.target_group_arn
}

output "db_endpoint" {
  description = "Endpoint privé RDS (non joignable depuis Internet)."
  value       = module.database.db_endpoint
}

output "db_secret_arn" {
  description = "Secret Secrets Manager contenant les identifiants RDS."
  value       = module.database.db_secret_arn
}

output "s3_bucket" {
  description = "Bucket S3 du projet."
  value       = module.storage.bucket_id
}
