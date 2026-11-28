terraform {
  required_version = ">= 1.10.0" # use_lockfile (verrou S3 natif) requiert 1.10+

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  # Backend distant S3 : chiffré, versionné, verrouillé par fichier .tflock.
  # Le nom du bucket (unique, contient l'ID du compte) est passé à l'init :
  #   terraform init -backend-config="bucket=<state-bucket>"
  backend "s3" {
    key          = "prod/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
