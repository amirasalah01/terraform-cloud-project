variable "aws_region" {
  description = "Région AWS de déploiement."
  type        = string
  default     = "us-east-1"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]$", var.aws_region))
    error_message = "aws_region doit être un nom de région AWS valide (ex : us-east-1)."
  }
}

variable "project_name" {
  description = "Préfixe de nommage <projet>-<environnement>-<ressource>."
  type        = string
  default     = "cloud5"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,14}$", var.project_name))
    error_message = "project_name : 3 à 15 caractères, minuscules, chiffres et tirets."
  }
}

variable "environment" {
  description = "Nom de l'environnement."
  type        = string

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment doit valoir dev, test ou prod."
  }
}

variable "owner" {
  description = "Propriétaire / équipe responsable (tag Owner)."
  type        = string
}

variable "vpc_cidr" {
  description = "Bloc réseau principal du VPC."
  type        = string
  default     = "10.20.0.0/16"
}

variable "az_count" {
  description = "Nombre de zones de disponibilité utilisées."
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 3
    error_message = "az_count doit valoir 2 ou 3."
  }
}

variable "public_subnet_cidrs" {
  description = "CIDR des subnets publics (un par AZ)."
  type        = list(string)
  default     = ["10.20.1.0/24", "10.20.2.0/24"]
}

variable "app_subnet_cidrs" {
  description = "CIDR des subnets privés applicatifs (un par AZ)."
  type        = list(string)
  default     = ["10.20.11.0/24", "10.20.12.0/24"]
}

variable "db_subnet_cidrs" {
  description = "CIDR des subnets privés base de données (un par AZ)."
  type        = list(string)
  default     = ["10.20.21.0/24", "10.20.22.0/24"]
}

variable "single_nat_gateway" {
  description = "Une seule NAT Gateway (true, économique) ou une par AZ (false, haute dispo)."
  type        = bool
  default     = true
}

variable "allowed_http_cidrs" {
  description = "Plages autorisées à joindre l'ALB."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "certificate_arn" {
  description = "Certificat ACM pour HTTPS (vide = HTTP uniquement)."
  type        = string
  default     = ""
}

variable "instance_type" {
  description = "Type d'instance EC2."
  type        = string
  default     = "t3.micro"
}

variable "min_size" {
  description = "Nombre minimal d'instances."
  type        = number
  default     = 2
}

variable "max_size" {
  description = "Nombre maximal d'instances."
  type        = number
  default     = 4
}

variable "desired_capacity" {
  description = "Nombre d'instances souhaité au déploiement."
  type        = number
  default     = 2

  validation {
    condition     = var.desired_capacity >= 2
    error_message = "desired_capacity doit être >= 2 (haute disponibilité)."
  }
}

variable "db_instance_class" {
  description = "Classe RDS."
  type        = string
  default     = "db.t3.micro"
}

variable "db_multi_az" {
  description = "RDS Multi-AZ."
  type        = bool
  default     = false
}

variable "db_backup_retention_days" {
  description = "Rétention des sauvegardes RDS (jours)."
  type        = number
  default     = 1
}

variable "log_retention_days" {
  description = "Conservation des journaux ALB dans S3 (jours)."
  type        = number
  default     = 90
}

variable "create_iam_role" {
  description = "Créer le rôle IAM EC2 (false en AWS Academy Learner Lab)."
  type        = bool
  default     = true
}

variable "existing_instance_profile_name" {
  description = "Profil d'instance existant utilisé si create_iam_role = false."
  type        = string
  default     = "LabInstanceProfile"
}

variable "s3_create_bucket_with_cli" {
  description = "Créer les buckets via l'AWS CLI (contournement SCP AWS Academy Learner Lab)."
  type        = bool
  default     = false
}

variable "enable_instance_refresh" {
  description = "Instance refresh de l'ASG (false en AWS Academy Learner Lab)."
  type        = bool
  default     = true
}
