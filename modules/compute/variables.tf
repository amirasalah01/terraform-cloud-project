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

variable "instance_type" {
  description = "Type d'instance EC2."
  type        = string
  default     = "t3.micro"

  validation {
    condition     = can(regex("^t3\\.(nano|micro|small|medium)$", var.instance_type))
    error_message = "Seuls t3.nano, t3.micro, t3.small et t3.medium sont autorisés (maîtrise des coûts)."
  }
}

variable "app_subnet_ids" {
  description = "Subnets privés applicatifs où l'ASG lance les instances."
  type        = list(string)

  validation {
    condition     = length(var.app_subnet_ids) >= 2
    error_message = "Au moins deux subnets (deux AZ) sont nécessaires."
  }
}

variable "app_sg_id" {
  description = "Security Group des instances applicatives."
  type        = string
}

variable "target_group_arn" {
  description = "Target Group de l'ALB dans lequel enregistrer les instances."
  type        = string
}

variable "instance_profile_name" {
  description = "Profil d'instance IAM attaché aux instances."
  type        = string
}

variable "min_size" {
  description = "Nombre minimal d'instances."
  type        = number
  default     = 2

  validation {
    condition     = var.min_size >= 2
    error_message = "min_size doit être >= 2 pour résister à la panne d'une instance."
  }
}

variable "max_size" {
  description = "Nombre maximal d'instances."
  type        = number
  default     = 4

  validation {
    condition     = var.max_size <= 10
    error_message = "max_size est plafonné à 10 (maîtrise des coûts)."
  }
}

variable "desired_capacity" {
  description = "Capacité souhaitée au déploiement."
  type        = number
  default     = 2
}

variable "cpu_target" {
  description = "Cible de CPU moyen (%) pour la politique de scaling."
  type        = number
  default     = 50

  validation {
    condition     = var.cpu_target >= 10 && var.cpu_target <= 90
    error_message = "cpu_target doit être compris entre 10 et 90."
  }
}

variable "detailed_monitoring" {
  description = "Activer le monitoring CloudWatch détaillé (1 min, payant)."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags propagés aux instances et volumes lancés par l'ASG."
  type        = map(string)
  default     = {}
}

variable "enable_instance_refresh" {
  description = "Remplacer progressivement les instances quand le Launch Template change (false en Learner Lab : action interdite par SCP)."
  type        = bool
  default     = true
}
