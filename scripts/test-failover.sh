#!/usr/bin/env bash
# Test de panne : arrête une instance de l'ASG et vérifie que le service reste disponible.
# Usage : ./scripts/test-failover.sh <dev|test|prod>
set -euo pipefail
ENV="${1:-dev}"
DIR="$(cd "$(dirname "$0")/.." && pwd)/environments/$ENV"
URL="$(terraform -chdir="$DIR" output -raw alb_url)"
ASG="$(terraform -chdir="$DIR" output -raw asg_name)"

VICTIM="$(aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
  --query 'AutoScalingGroups[0].Instances[0].InstanceId' --output text)"
echo "Arrêt de l'instance $VICTIM ..."
aws ec2 stop-instances --instance-ids "$VICTIM" >/dev/null

for i in $(seq 1 20); do
  CODE=$(curl -s -o /tmp/page.html -w '%{http_code}' "$URL" || true)
  HOST=$(grep -o 'i-[0-9a-f]\{17\}' /tmp/page.html | head -1 || true)
  echo "$(date +%T) HTTP $CODE servi par $HOST"
  sleep 3
done
