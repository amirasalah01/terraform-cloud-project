#!/usr/bin/env bash
# Usage : ./scripts/tf.sh <dev|test|prod> <init|plan|apply|destroy|fmt|validate>
# Enchaîne les commandes Terraform d'un environnement avec le backend S3.
set -euo pipefail

ENV="${1:?environnement requis (dev|test|prod)}"
ACTION="${2:?action requise}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$ROOT/environments/$ENV"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
STATE_BUCKET="${TF_STATE_BUCKET:-cloud5-tfstate-$ACCOUNT_ID}"

case "$ACTION" in
  fmt)      terraform fmt -check -recursive "$ROOT" ;;
  init)     terraform -chdir="$DIR" init -input=false -backend-config="bucket=$STATE_BUCKET" ;;
  validate) terraform -chdir="$DIR" validate ;;
  plan)     terraform -chdir="$DIR" plan -input=false -out=tfplan
            terraform -chdir="$DIR" show -no-color tfplan > "$DIR/plan.txt"
            echo "Plan lisible : $DIR/plan.txt" ;;
  apply)    terraform -chdir="$DIR" apply -input=false tfplan ;;
  destroy)  terraform -chdir="$DIR" destroy ;;
  *)        echo "Action inconnue : $ACTION" >&2; exit 1 ;;
esac
