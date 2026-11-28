# Environnement PROD - haute disponibilité. Apply soumis à validation manuelle.
aws_region   = "us-east-1"
project_name = "cloud5"
environment  = "prod"
owner        = "equipe-cloud5"

vpc_cidr            = "10.40.0.0/16"
public_subnet_cidrs = ["10.40.1.0/24", "10.40.2.0/24"]
app_subnet_cidrs    = ["10.40.11.0/24", "10.40.12.0/24"]
db_subnet_cidrs     = ["10.40.21.0/24", "10.40.22.0/24"]
single_nat_gateway  = false # une NAT Gateway par AZ

instance_type    = "t3.small"
min_size         = 2
max_size         = 6
desired_capacity = 2

db_instance_class        = "db.t3.small"
db_multi_az              = true
db_backup_retention_days = 7

log_retention_days = 365

# Compte AWS classique : rôle IAM dédié au moindre privilège.
# (Mettre false + LabInstanceProfile pour un essai en Learner Lab.)
create_iam_role = true
