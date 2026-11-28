output "bucket_id" {
  description = "Nom du bucket S3 du projet."
  value       = aws_s3_bucket.this.id
}

output "bucket_arn" {
  description = "ARN du bucket S3 du projet."
  value       = aws_s3_bucket.this.arn
}

output "alb_logs_prefix" {
  description = "Préfixe utilisé par l'ALB pour ses journaux d'accès."
  value       = "alb-logs"
}
