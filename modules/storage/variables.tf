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

variable "force_destroy" {
  description = "Autoriser terraform destroy même si le bucket contient des objets (true en dev/test, false en prod)."
  type        = bool
  default     = false
}

variable "log_retention_days" {
  description = "Durée de conservation des journaux ALB (jours)."
  type        = number
  default     = 90

  validation {
    condition     = var.log_retention_days > 30
    error_message = "log_retention_days doit être supérieur à 30 (transition STANDARD_IA à 30 jours)."
  }
}

variable "create_bucket_with_cli" {
  description = "Créer le bucket via l'AWS CLI (contournement SCP AWS Academy Learner Lab). false sur un compte classique."
  type        = bool
  default     = false
}
