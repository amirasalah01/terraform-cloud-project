###############################################################################
# Bootstrap : crée le bucket S3 qui héberge l'état Terraform des 3 environnements.
# À exécuter UNE SEULE FOIS, avant "terraform init" des environnements.
# Son propre état reste local (il ne contient qu'un bucket, sans secret).
###############################################################################

terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = "shared"
      ManagedBy   = "Terraform"
      Owner       = var.owner
    }
  }
}

variable "aws_region" {
  description = "Région du bucket d'état."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Préfixe de nommage."
  type        = string
  default     = "cloud5"
}

variable "create_bucket_with_cli" {
  description = "Créer le bucket via l'AWS CLI (contournement SCP AWS Academy Learner Lab)."
  type        = bool
  default     = true
}

variable "owner" {
  description = "Propriétaire (tag Owner)."
  type        = string
  default     = "equipe-cloud5"
}

data "aws_caller_identity" "current" {}

locals {
  state_bucket = "${var.project_name}-tfstate-${data.aws_caller_identity.current.account_id}"
}

# AWS Academy Learner Lab : une SCP interdit s3:GetBucketObjectLockConfiguration,
# appel que la ressource aws_s3_bucket effectue systématiquement après création.
# Le bucket est donc créé par l'AWS CLI (idempotent) via terraform_data ;
# toute sa configuration reste gérée par les ressources Terraform ci-dessous.
# Sur un compte AWS classique : create_bucket_with_cli = false.
resource "aws_s3_bucket" "state" {
  count  = var.create_bucket_with_cli ? 0 : 1
  bucket = local.state_bucket

  lifecycle {
    prevent_destroy = true # l'historique des états ne doit jamais être perdu
  }
}

resource "terraform_data" "state_bucket" {
  count = var.create_bucket_with_cli ? 1 : 0
  input = local.state_bucket

  provisioner "local-exec" {
    interpreter = ["bash", "-c"]
    command     = "aws s3api head-bucket --bucket ${local.state_bucket} 2>/dev/null || aws s3api create-bucket --bucket ${local.state_bucket} --region ${var.aws_region} ${var.aws_region == "us-east-1" ? "" : "--create-bucket-configuration LocationConstraint=${var.aws_region}"}"
  }
}

locals {
  state_bucket_id  = var.create_bucket_with_cli ? terraform_data.state_bucket[0].output : aws_s3_bucket.state[0].id
  state_bucket_arn = "arn:aws:s3:::${local.state_bucket_id}"
}

resource "aws_s3_bucket_versioning" "state" {
  bucket = local.state_bucket_id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = local.state_bucket_id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms" # clé KMS gérée par AWS (aws/s3)
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "state" {
  bucket                  = local.state_bucket_id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "state" {
  bucket = local.state_bucket_id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

# Refuse tout accès non chiffré en transit.
data "aws_iam_policy_document" "state" {
  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [local.state_bucket_arn, "${local.state_bucket_arn}/*"]
    principals {
      type        = "*"
      identifiers = ["*"]
    }
    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "state" {
  bucket     = local.state_bucket_id
  policy     = data.aws_iam_policy_document.state.json
  depends_on = [aws_s3_bucket_public_access_block.state]
}

resource "aws_s3_bucket_lifecycle_configuration" "state" {
  bucket = local.state_bucket_id
  rule {
    id     = "old-state-versions"
    status = "Enabled"
    filter {}
    noncurrent_version_expiration {
      noncurrent_days = 90
    }
  }
  depends_on = [aws_s3_bucket_versioning.state]
}

output "state_bucket" {
  description = "Nom du bucket à passer à terraform init -backend-config=\"bucket=...\"."
  value       = local.state_bucket_id
}
