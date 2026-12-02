# Environnement DEV - dimensionnement minimal (AWS Academy Learner Lab).
# Aucune valeur sensible : le mot de passe RDS est généré par Terraform.
aws_region   = "us-east-1"
project_name = "cloud5"
environment  = "dev"
owner        = "equipe-cloud5"

vpc_cidr            = "10.20.0.0/16"
public_subnet_cidrs = ["10.20.1.0/24", "10.20.2.0/24"]
app_subnet_cidrs    = ["10.20.11.0/24", "10.20.12.0/24"]
db_subnet_cidrs     = ["10.20.21.0/24", "10.20.22.0/24"]
single_nat_gateway  = true

instance_type    = "t3.micro"
min_size         = 2
max_size         = 4
desired_capacity = 2

db_instance_class        = "db.t3.micro"
db_multi_az              = false
db_backup_retention_days = 1

log_retention_days = 60

# Learner Lab : création de rôles IAM interdite -> profil LabInstanceProfile.
create_iam_role                = false
existing_instance_profile_name = "LabInstanceProfile"

# Learner Lab : SCP bloquant s3:GetBucketObjectLockConfiguration -> création via CLI.
s3_create_bucket_with_cli = true

# Learner Lab : StartInstanceRefresh interdit par SCP
enable_instance_refresh = false
