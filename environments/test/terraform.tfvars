# Environnement TEST - proche de la prod mais réduit. Déploiement après revue.
aws_region   = "us-east-1"
project_name = "cloud5"
environment  = "test"
owner        = "equipe-cloud5"

vpc_cidr            = "10.30.0.0/16"
public_subnet_cidrs = ["10.30.1.0/24", "10.30.2.0/24"]
app_subnet_cidrs    = ["10.30.11.0/24", "10.30.12.0/24"]
db_subnet_cidrs     = ["10.30.21.0/24", "10.30.22.0/24"]
single_nat_gateway  = true

instance_type    = "t3.micro"
min_size         = 2
max_size         = 4
desired_capacity = 2

db_instance_class        = "db.t3.micro"
db_multi_az              = false
db_backup_retention_days = 3

log_retention_days = 60

create_iam_role                = false
existing_instance_profile_name = "LabInstanceProfile"

# Learner Lab : SCP bloquant s3:GetBucketObjectLockConfiguration -> création via CLI.
s3_create_bucket_with_cli = true

# Learner Lab : StartInstanceRefresh interdit par SCP
enable_instance_refresh = false
