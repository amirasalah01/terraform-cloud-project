variable "project_name" {
  description = "Préfixe de nommage des ressources (ex : cloud5)."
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

variable "vpc_cidr" {
  description = "Bloc CIDR principal du VPC."
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr doit être un bloc CIDR IPv4 valide (ex : 10.20.0.0/16)."
  }
}

variable "availability_zones" {
  description = "Liste des zones de disponibilité utilisées (au moins 2)."
  type        = list(string)

  validation {
    condition     = length(var.availability_zones) >= 2
    error_message = "Au moins deux zones de disponibilité sont requises pour la haute disponibilité."
  }
}

variable "public_subnet_cidrs" {
  description = "CIDR des subnets publics (un par AZ, même ordre que availability_zones)."
  type        = list(string)

  validation {
    condition     = alltrue([for c in var.public_subnet_cidrs : can(cidrhost(c, 0))])
    error_message = "Chaque valeur de public_subnet_cidrs doit être un CIDR valide."
  }
}

variable "app_subnet_cidrs" {
  description = "CIDR des subnets privés applicatifs (un par AZ)."
  type        = list(string)

  validation {
    condition     = alltrue([for c in var.app_subnet_cidrs : can(cidrhost(c, 0))])
    error_message = "Chaque valeur de app_subnet_cidrs doit être un CIDR valide."
  }
}

variable "db_subnet_cidrs" {
  description = "CIDR des subnets privés base de données (un par AZ)."
  type        = list(string)

  validation {
    condition     = alltrue([for c in var.db_subnet_cidrs : can(cidrhost(c, 0))])
    error_message = "Chaque valeur de db_subnet_cidrs doit être un CIDR valide."
  }
}

variable "single_nat_gateway" {
  description = "true = une seule NAT Gateway (économique, dev/test) ; false = une NAT par AZ (prod)."
  type        = bool
  default     = true
}
