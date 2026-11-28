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
  description = "ID du VPC dans lequel créer les Security Groups."
  type        = string
}

variable "app_port" {
  description = "Port d'écoute de l'application sur les instances."
  type        = number
  default     = 80

  validation {
    condition     = var.app_port > 0 && var.app_port < 65536
    error_message = "app_port doit être compris entre 1 et 65535."
  }
}

variable "db_port" {
  description = "Port de la base de données (3306 pour MySQL)."
  type        = number
  default     = 3306
}

variable "allowed_http_cidrs" {
  description = "Plages autorisées à joindre l'ALB en HTTP/HTTPS."
  type        = list(string)
  default     = ["0.0.0.0/0"]

  validation {
    condition     = alltrue([for c in var.allowed_http_cidrs : can(cidrhost(c, 0))])
    error_message = "Chaque valeur de allowed_http_cidrs doit être un CIDR valide."
  }
}

variable "create_iam_role" {
  description = "Créer le rôle IAM EC2 du projet. Mettre false en AWS Academy Learner Lab (création IAM interdite)."
  type        = bool
  default     = true
}

variable "s3_bucket_arn" {
  description = "ARN du bucket S3 auquel les instances ont un accès en lecture (préfixe app/)."
  type        = string
  default     = ""
}
