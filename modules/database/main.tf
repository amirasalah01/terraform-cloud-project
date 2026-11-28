###############################################################################
# Module database
# RDS MySQL dans un DB Subnet Group privé, chiffré, non accessible publiquement.
# Le mot de passe est généré par Terraform (jamais écrit dans Git) puis stocké
# dans AWS Secrets Manager ; l'état Terraform qui le contient est chiffré.
###############################################################################

locals {
  name_prefix = "${var.project_name}-${var.environment}"
}

resource "random_password" "master" {
  length           = 24
  special          = true
  override_special = "!#$%^*()-_=+[]{}" # caractères acceptés par RDS (pas de / @ " ni espace)
}

resource "aws_secretsmanager_secret" "db" {
  name                    = "${local.name_prefix}-db-credentials"
  description             = "Identifiants de la base RDS ${local.name_prefix}"
  recovery_window_in_days = var.secret_recovery_window_days
}

resource "aws_secretsmanager_secret_version" "db" {
  secret_id = aws_secretsmanager_secret.db.id
  secret_string = jsonencode({
    engine   = "mysql"
    host     = aws_db_instance.this.address
    port     = aws_db_instance.this.port
    dbname   = var.db_name
    username = var.db_username
    password = random_password.master.result
  })
}

resource "aws_db_subnet_group" "this" {
  name        = "${local.name_prefix}-db-subnets"
  description = "Subnets prives dedies a la base de donnees"
  subnet_ids  = var.db_subnet_ids

  tags = { Name = "${local.name_prefix}-db-subnets" }
}

resource "aws_db_parameter_group" "this" {
  name        = "${local.name_prefix}-mysql8"
  family      = "mysql8.0"
  description = "Parametres MySQL ${local.name_prefix}"

  # Refuser les connexions non chiffrées.
  parameter {
    name  = "require_secure_transport"
    value = "1"
  }

  parameter {
    name  = "character_set_server"
    value = "utf8mb4"
  }
}

resource "aws_db_instance" "this" {
  identifier     = "${local.name_prefix}-db"
  engine         = "mysql"
  engine_version = var.engine_version
  instance_class = var.db_instance_class

  allocated_storage     = var.allocated_storage
  max_allocated_storage = var.allocated_storage * 2
  storage_type          = "gp3"
  storage_encrypted     = true

  db_name  = var.db_name
  username = var.db_username
  password = random_password.master.result
  port     = 3306

  db_subnet_group_name   = aws_db_subnet_group.this.name
  parameter_group_name   = aws_db_parameter_group.this.name
  vpc_security_group_ids = [var.db_sg_id]
  publicly_accessible    = false
  multi_az               = var.multi_az

  backup_retention_period    = var.backup_retention_days
  auto_minor_version_upgrade = true
  copy_tags_to_snapshot      = true
  deletion_protection        = var.deletion_protection
  skip_final_snapshot        = var.skip_final_snapshot
  final_snapshot_identifier  = var.skip_final_snapshot ? null : "${local.name_prefix}-db-final"

  tags = { Name = "${local.name_prefix}-db" }
}
