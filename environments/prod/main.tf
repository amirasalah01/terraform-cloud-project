###############################################################################
# Composition de l'environnement : assemble les 6 modules communs.
# Ce fichier est identique dans dev, test et prod ; seules les variables
# (terraform.tfvars) et la clé du backend changent.
###############################################################################

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.common_tags
  }
}

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
    Owner       = var.owner
  }

  # Les N premières AZ disponibles de la région.
  azs = slice(data.aws_availability_zones.available.names, 0, var.az_count)

  # Learner Lab : profil existant ; compte classique : profil créé par le module security.
  instance_profile_name = var.create_iam_role ? module.security.instance_profile_name : var.existing_instance_profile_name
}

module "network" {
  source = "../../modules/network"

  project_name        = var.project_name
  environment         = var.environment
  vpc_cidr            = var.vpc_cidr
  availability_zones  = local.azs
  public_subnet_cidrs = var.public_subnet_cidrs
  app_subnet_cidrs    = var.app_subnet_cidrs
  db_subnet_cidrs     = var.db_subnet_cidrs
  single_nat_gateway  = var.single_nat_gateway
}

module "storage" {
  source = "../../modules/storage"

  project_name       = var.project_name
  environment        = var.environment
  force_destroy      = var.environment != "prod"
  log_retention_days = var.log_retention_days

  create_bucket_with_cli = var.s3_create_bucket_with_cli
}

module "security" {
  source = "../../modules/security"

  project_name       = var.project_name
  environment        = var.environment
  vpc_id             = module.network.vpc_id
  app_port           = 80
  db_port            = 3306
  allowed_http_cidrs = var.allowed_http_cidrs
  create_iam_role    = var.create_iam_role
  s3_bucket_arn      = module.storage.bucket_arn
}

module "load_balancer" {
  source = "../../modules/load-balancer"

  project_name               = var.project_name
  environment                = var.environment
  vpc_id                     = module.network.vpc_id
  public_subnet_ids          = module.network.public_subnet_ids
  alb_sg_id                  = module.security.alb_sg_id
  app_port                   = 80
  health_check_path          = "/health"
  certificate_arn            = var.certificate_arn
  access_logs_bucket         = module.storage.bucket_id
  access_logs_prefix         = module.storage.alb_logs_prefix
  enable_deletion_protection = var.environment == "prod"
}

module "compute" {
  source = "../../modules/compute"

  project_name          = var.project_name
  environment           = var.environment
  instance_type         = var.instance_type
  app_subnet_ids        = module.network.app_subnet_ids
  app_sg_id             = module.security.app_sg_id
  target_group_arn      = module.load_balancer.target_group_arn
  instance_profile_name = local.instance_profile_name
  min_size              = var.min_size
  max_size              = var.max_size
  desired_capacity      = var.desired_capacity
  detailed_monitoring   = var.environment == "prod"
  tags                  = local.common_tags
}

module "database" {
  source = "../../modules/database"

  project_name          = var.project_name
  environment           = var.environment
  db_subnet_ids         = module.network.db_subnet_ids
  db_sg_id              = module.security.db_sg_id
  db_instance_class     = var.db_instance_class
  multi_az              = var.db_multi_az
  backup_retention_days = var.db_backup_retention_days
  deletion_protection   = var.environment == "prod"
  skip_final_snapshot   = var.environment != "prod"
}
