output "db_endpoint" {
  description = "Point de terminaison privé de la base (host:port)."
  value       = aws_db_instance.this.endpoint
}

output "db_address" {
  description = "Nom DNS privé de la base."
  value       = aws_db_instance.this.address
}

output "db_identifier" {
  description = "Identifiant de l'instance RDS."
  value       = aws_db_instance.this.identifier
}

output "db_secret_arn" {
  description = "ARN du secret Secrets Manager contenant les identifiants."
  value       = aws_secretsmanager_secret.db.arn
}
