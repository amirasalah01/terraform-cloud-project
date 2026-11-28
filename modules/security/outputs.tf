output "alb_sg_id" {
  description = "ID du Security Group de l'ALB."
  value       = aws_security_group.alb.id
}

output "app_sg_id" {
  description = "ID du Security Group des instances applicatives."
  value       = aws_security_group.app.id
}

output "db_sg_id" {
  description = "ID du Security Group de la base de données."
  value       = aws_security_group.db.id
}

output "instance_profile_name" {
  description = "Nom du profil d'instance créé (null si create_iam_role = false)."
  value       = var.create_iam_role ? aws_iam_instance_profile.ec2[0].name : null
}
