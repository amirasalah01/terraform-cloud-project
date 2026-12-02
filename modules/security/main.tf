###############################################################################
# Module security
# Security Groups en chaîne (Internet -> ALB -> App -> DB) et rôle IAM EC2
# respectant le moindre privilège.
###############################################################################

locals {
  name_prefix = "${var.project_name}-${var.environment}"
}

# --------------------------------------------------------------------------- #
# Security Group du Load Balancer : HTTP/HTTPS depuis Internet
# --------------------------------------------------------------------------- #
resource "aws_security_group" "alb" {
  name        = "${local.name_prefix}-sg-alb"
  description = "ALB - HTTP/HTTPS depuis Internet"
  vpc_id      = var.vpc_id

  tags = { Name = "${local.name_prefix}-sg-alb" }
}

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  for_each = toset(var.allowed_http_cidrs)

  security_group_id = aws_security_group.alb.id
  description       = "HTTP depuis ${each.value}"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = each.value
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  for_each = toset(var.allowed_http_cidrs)

  security_group_id = aws_security_group.alb.id
  description       = "HTTPS depuis ${each.value}"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = each.value
}

# L'ALB ne peut parler qu'aux instances applicatives, sur le port de l'app.
resource "aws_vpc_security_group_egress_rule" "alb_to_app" {
  security_group_id            = aws_security_group.alb.id
  description                  = "Vers les instances applicatives"
  ip_protocol                  = "tcp"
  from_port                    = var.app_port
  to_port                      = var.app_port
  referenced_security_group_id = aws_security_group.app.id
}

# --------------------------------------------------------------------------- #
# Security Group applicatif : trafic Web UNIQUEMENT depuis le SG de l'ALB
# Pas de SSH : l'administration passe par AWS Systems Manager Session Manager.
# --------------------------------------------------------------------------- #
resource "aws_security_group" "app" {
  name        = "${local.name_prefix}-sg-app"
  description = "Instances applicatives - trafic Web depuis ALB uniquement"
  vpc_id      = var.vpc_id

  tags = { Name = "${local.name_prefix}-sg-app" }
}

resource "aws_vpc_security_group_ingress_rule" "app_from_alb" {
  security_group_id            = aws_security_group.app.id
  description                  = "HTTP depuis le SG ALB"
  ip_protocol                  = "tcp"
  from_port                    = var.app_port
  to_port                      = var.app_port
  referenced_security_group_id = aws_security_group.alb.id
}

# Sortie HTTPS/HTTP (mises à jour de paquets via la NAT, API AWS/SSM).
# Risque accepte (docs/security-exceptions.md) : sortie via NAT uniquement (paquets dnf, SSM), aucune entree depuis Internet.
#trivy:ignore:AVD-AWS-0104
#trivy:ignore:AWS-0104
resource "aws_vpc_security_group_egress_rule" "app_https" {
  security_group_id = aws_security_group.app.id
  description       = "HTTPS sortant (paquets, SSM)"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

# Risque accepte (docs/security-exceptions.md) : sortie via NAT uniquement (paquets dnf, SSM), aucune entree depuis Internet.
#trivy:ignore:AVD-AWS-0104
#trivy:ignore:AWS-0104
resource "aws_vpc_security_group_egress_rule" "app_http" {
  security_group_id = aws_security_group.app.id
  description       = "HTTP sortant (depots de paquets)"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "app_to_db" {
  security_group_id            = aws_security_group.app.id
  description                  = "Vers la base de donnees"
  ip_protocol                  = "tcp"
  from_port                    = var.db_port
  to_port                      = var.db_port
  referenced_security_group_id = aws_security_group.db.id
}

# --------------------------------------------------------------------------- #
# Security Group base de données : connexions UNIQUEMENT depuis le SG app
# Aucune règle de sortie (la base n'initie aucune connexion).
# --------------------------------------------------------------------------- #
resource "aws_security_group" "db" {
  name        = "${local.name_prefix}-sg-db"
  description = "RDS - connexions depuis le SG applicatif uniquement"
  vpc_id      = var.vpc_id

  tags = { Name = "${local.name_prefix}-sg-db" }
}

resource "aws_vpc_security_group_ingress_rule" "db_from_app" {
  security_group_id            = aws_security_group.db.id
  description                  = "MySQL depuis le SG applicatif"
  ip_protocol                  = "tcp"
  from_port                    = var.db_port
  to_port                      = var.db_port
  referenced_security_group_id = aws_security_group.app.id
}

# --------------------------------------------------------------------------- #
# IAM : rôle EC2 au moindre privilège
#  - SSM Session Manager (administration sans SSH ni port ouvert)
#  - Lecture seule sur le préfixe "app/" du bucket S3 du projet
# En AWS Academy Learner Lab la création de rôles IAM est interdite :
# create_iam_role = false et on réutilise le profil existant (LabInstanceProfile).
# --------------------------------------------------------------------------- #
data "aws_iam_policy_document" "ec2_assume" {
  count = var.create_iam_role ? 1 : 0

  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "ec2" {
  count = var.create_iam_role ? 1 : 0

  name               = "${local.name_prefix}-ec2-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume[0].json
}

resource "aws_iam_role_policy_attachment" "ssm" {
  count = var.create_iam_role ? 1 : 0

  role       = aws_iam_role.ec2[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

data "aws_iam_policy_document" "s3_read" {
  count = var.create_iam_role ? 1 : 0

  statement {
    sid       = "ListAppPrefix"
    actions   = ["s3:ListBucket"]
    resources = [var.s3_bucket_arn]
    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["app/*"]
    }
  }

  statement {
    sid       = "ReadAppObjects"
    actions   = ["s3:GetObject"]
    resources = ["${var.s3_bucket_arn}/app/*"]
  }
}

resource "aws_iam_role_policy" "s3_read" {
  count = var.create_iam_role ? 1 : 0

  name   = "${local.name_prefix}-s3-read-app"
  role   = aws_iam_role.ec2[0].id
  policy = data.aws_iam_policy_document.s3_read[0].json
}

resource "aws_iam_instance_profile" "ec2" {
  count = var.create_iam_role ? 1 : 0

  name = "${local.name_prefix}-ec2-profile"
  role = aws_iam_role.ec2[0].name
}
