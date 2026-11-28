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

variable "db_subnet_ids" {
  description = "Subnets privés dédiés à la base (au moins 2 AZ)."
  type        = list(string)

  validation {
    condition     = length(var.db_subnet_ids) >= 2
    error_message = "Un DB Subnet Group RDS exige au moins deux AZ."
  }
}

variable "db_sg_id" {
  description = "Security Group de la base de données."
  type        = string
}

variable "db_instance_class" {
  description = "Classe d'instance RDS."
  type        = string
  default     = "db.t3.micro"

  validation {
    condition     = can(regex("^db\\.t3\\.(micro|small|medium)$", var.db_instance_class))
    error_message = "Seules db.t3.micro, db.t3.small et db.t3.medium sont autorisées."
  }
}

variable "engine_version" {
  description = "Version majeure.mineure de MySQL."
  type        = string
  default     = "8.0"
}

variable "allocated_storage" {
  description = "Stockage alloué (Go)."
  type        = number
  default     = 20

  validation {
    condition     = var.allocated_storage >= 20 && var.allocated_storage <= 100
    error_message = "allocated_storage doit être compris entre 20 et 100 Go."
  }
}

variable "db_name" {
  description = "Nom de la base initiale."
  type        = string
  default     = "appdb"

  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9_]{0,63}$", var.db_name))
    error_message = "db_name doit commencer par une lettre et ne contenir que lettres, chiffres et _."
  }
}

variable "db_username" {
  description = "Nom de l'utilisateur administrateur (le mot de passe est généré)."
  type        = string
  default     = "dbadmin"

  validation {
    condition     = !contains(["admin", "root", "mysql"], lower(var.db_username))
    error_message = "db_username ne doit pas être un nom réservé ou trivial (admin, root, mysql)."
  }
}

variable "multi_az" {
  description = "Déployer une réplique synchrone dans une seconde AZ (prod)."
  type        = bool
  default     = false
}

variable "backup_retention_days" {
  description = "Durée de rétention des sauvegardes automatiques (0 = désactivé)."
  type        = number
  default     = 1
}

variable "deletion_protection" {
  description = "Empêcher la suppression de la base (true en prod)."
  type        = bool
  default     = false
}

variable "skip_final_snapshot" {
  description = "Ne pas créer de snapshot final à la destruction (true en dev/test)."
  type        = bool
  default     = true
}

variable "secret_recovery_window_days" {
  description = "Fenêtre de récupération du secret après suppression (0 = suppression immédiate)."
  type        = number
  default     = 0
}
