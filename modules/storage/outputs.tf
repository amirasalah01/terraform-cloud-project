output "bucket_id" {
  description = "Nom du bucket S3 du projet."
  value       = local.bucket_id
}

output "bucket_arn" {
  description = "ARN du bucket S3 du projet."
  value       = local.bucket_arn
}

output "alb_logs_prefix" {
  description = "Préfixe utilisé par l'ALB pour ses journaux d'accès."
  value       = "alb-logs"
}
