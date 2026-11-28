variable "project_name" {
  description = "Préfixe de nommage des ressources."
  type        = string
}

variable "environment" {
  description = "Nom de l'environnement (dev, test ou prod)."
  type        = string

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment doit valoir dev, test ou prod."
  }
}

variable "vpc_id" {
  description = "ID du VPC."
  type        = string
}

variable "public_subnet_ids" {
  description = "Subnets publics où placer l'ALB (au moins 2 AZ)."
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_ids) >= 2
    error_message = "Un ALB nécessite au moins deux subnets dans deux AZ différentes."
  }
}

variable "alb_sg_id" {
  description = "Security Group à associer à l'ALB."
  type        = string
}

variable "app_port" {
  description = "Port des instances cibles."
  type        = number
  default     = 80
}

variable "health_check_path" {
  description = "Chemin HTTP utilisé par le health check du Target Group."
  type        = string
  default     = "/"

  validation {
    condition     = startswith(var.health_check_path, "/")
    error_message = "health_check_path doit commencer par /."
  }
}

variable "certificate_arn" {
  description = "ARN d'un certificat ACM. Vide = pas de listener HTTPS (aucun domaine disponible)."
  type        = string
  default     = ""
}

variable "access_logs_bucket" {
  description = "Bucket S3 recevant les journaux d'accès de l'ALB (vide = désactivé)."
  type        = string
  default     = ""
}

variable "access_logs_prefix" {
  description = "Préfixe des journaux d'accès dans le bucket."
  type        = string
  default     = "alb-logs"
}

variable "enable_deletion_protection" {
  description = "Protection contre la suppression de l'ALB (true recommandé en prod)."
  type        = bool
  default     = false
}
