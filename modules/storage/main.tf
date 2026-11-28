###############################################################################
# Module storage
# Bucket S3 du projet : ressources applicatives (app/), journaux d'accès de
# l'ALB (alb-logs/) et sauvegardes (backups/).
# Accès public bloqué, versioning, chiffrement, TLS obligatoire, cycle de vie.
###############################################################################

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}
data "aws_elb_service_account" "this" {}

locals {
  name_prefix = "${var.project_name}-${var.environment}"
  # Nom globalement unique : <projet>-<env>-assets-<account_id>
  bucket_name = "${local.name_prefix}-assets-${data.aws_caller_identity.current.account_id}"
}

resource "aws_s3_bucket" "this" {
  count = var.create_bucket_with_cli ? 0 : 1

  bucket        = local.bucket_name
  force_destroy = var.force_destroy

  tags = { Name = local.bucket_name }
}

# AWS Academy Learner Lab : une SCP interdit s3:GetBucketObjectLockConfiguration,
# lu systématiquement par aws_s3_bucket. Le bucket est alors créé / supprimé par
# l'AWS CLI, piloté par Terraform ; sa configuration reste en ressources Terraform.
resource "terraform_data" "bucket" {
  count = var.create_bucket_with_cli ? 1 : 0
  input = local.bucket_name

  provisioner "local-exec" {
    interpreter = ["bash", "-c"]
    command     = "aws s3api head-bucket --bucket ${local.bucket_name} 2>/dev/null || aws s3api create-bucket --bucket ${local.bucket_name} --region ${data.aws_region.current.name} ${data.aws_region.current.name == "us-east-1" ? "" : "--create-bucket-configuration LocationConstraint=${data.aws_region.current.name}"}"
  }

  # Destruction : vide le bucket (toutes versions) puis le supprime.
  provisioner "local-exec" {
    when        = destroy
    interpreter = ["bash", "-c"]
    command     = <<-EOT
      for q in Versions DeleteMarkers; do
        o=$(aws s3api list-object-versions --bucket ${self.input} --output json --query "{Objects: $q[].{Key:Key,VersionId:VersionId}}")
        if echo "$o" | grep -q VersionId; then aws s3api delete-objects --bucket ${self.input} --delete "$o" > /dev/null; fi
      done
      aws s3 rb s3://${self.input} --force
    EOT
  }
}

locals {
  bucket_id  = var.create_bucket_with_cli ? terraform_data.bucket[0].output : aws_s3_bucket.this[0].id
  bucket_arn = "arn:aws:s3:::${local.bucket_id}"
}

resource "aws_s3_bucket_public_access_block" "this" {
  bucket = local.bucket_id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "this" {
  bucket = local.bucket_id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_versioning" "this" {
  bucket = local.bucket_id

  versioning_configuration {
    status = "Enabled"
  }
}

# SSE-S3 (AES-256) : seul chiffrement accepté par les journaux d'accès ALB.
resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = local.bucket_id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "this" {
  bucket = local.bucket_id

  rule {
    id     = "alb-logs-expiration"
    status = "Enabled"

    filter {
      prefix = "alb-logs/"
    }

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }

    expiration {
      days = var.log_retention_days
    }
  }

  rule {
    id     = "backups-archive"
    status = "Enabled"

    filter {
      prefix = "backups/"
    }

    transition {
      days          = 30
      storage_class = "GLACIER"
    }
  }

  rule {
    id     = "noncurrent-versions-cleanup"
    status = "Enabled"

    filter {}

    noncurrent_version_expiration {
      noncurrent_days = 30
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  depends_on = [aws_s3_bucket_versioning.this]
}

# Politique : TLS obligatoire + écriture des logs par le service ELB.
data "aws_iam_policy_document" "bucket" {
  statement {
    sid     = "DenyInsecureTransport"
    effect  = "Deny"
    actions = ["s3:*"]
    resources = [
      local.bucket_arn,
      "${local.bucket_arn}/*",
    ]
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

  statement {
    sid       = "AllowALBAccessLogs"
    effect    = "Allow"
    actions   = ["s3:PutObject"]
    resources = ["${local.bucket_arn}/alb-logs/AWSLogs/${data.aws_caller_identity.current.account_id}/*"]
    principals {
      type        = "AWS"
      identifiers = [data.aws_elb_service_account.this.arn]
    }
  }
}

resource "aws_s3_bucket_policy" "this" {
  bucket = local.bucket_id
  policy = data.aws_iam_policy_document.bucket.json

  depends_on = [aws_s3_bucket_public_access_block.this]
}

# Fichier d'exemple déposé dans app/ (lisible par les instances).
resource "aws_s3_object" "readme" {
  bucket       = local.bucket_id
  key          = "app/README.txt"
  content      = "Ressources applicatives du projet ${var.project_name} (${var.environment}) - region ${data.aws_region.current.name}"
  content_type = "text/plain"
}
