#!/usr/bin/env bash
# Exécute les tests obligatoires sur un environnement déployé et enregistre
# chaque résultat dans docs/logs/ (sert de preuve pour le rapport).
# Usage : ./scripts/run-tests.sh [dev|test|prod]
set -uo pipefail
ENV="${1:-dev}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$ROOT/environments/$ENV"
L="$ROOT/docs/logs"
mkdir -p "$L"
out() { terraform -chdir="$DIR" output -raw "$1"; }

URL="$(out alb_url)"; ASG="$(out asg_name)"; TG="$(out target_group_arn)"
VPC="$(out vpc_id)"; DB="$(out db_endpoint)"; BUCKET="$(out s3_bucket)"
DBID="cloud5-$ENV-db"

echo "== outputs";   terraform -chdir="$DIR" output -no-color > "$L/10-outputs.log"

echo "== réseau"
{
  aws ec2 describe-vpcs --vpc-ids "$VPC" --query 'Vpcs[].{VPC:VpcId,CIDR:CidrBlock,Etat:State}' --output table
  aws ec2 describe-subnets --filters "Name=vpc-id,Values=$VPC" \
    --query 'sort_by(Subnets,&CidrBlock)[].{Nom:Tags[?Key==`Name`]|[0].Value,CIDR:CidrBlock,AZ:AvailabilityZone,IPPubliqueAuto:MapPublicIpOnLaunch}' --output table
  aws ec2 describe-nat-gateways --filter "Name=vpc-id,Values=$VPC" --query 'NatGateways[].{NAT:NatGatewayId,Etat:State,Subnet:SubnetId}' --output table
} > "$L/11-network.log" 2>&1

echo "== security groups"
aws ec2 describe-security-groups --filters "Name=vpc-id,Values=$VPC" "Name=group-name,Values=cloud5-$ENV-sg-*" \
  --query 'SecurityGroups[].{Nom:GroupName,Id:GroupId,Entrant:IpPermissions[].{Port:FromPort,Source_CIDR:IpRanges[].CidrIp,Source_SG:UserIdGroupPairs[].GroupId}}' \
  --output yaml > "$L/12-security-groups.log" 2>&1

echo "== load balancer"
{
  aws elbv2 describe-load-balancers --names "cloud5-$ENV-alb" --query 'LoadBalancers[].{ALB:LoadBalancerName,DNS:DNSName,Schema:Scheme,Etat:State.Code,AZ:join(`, `,AvailabilityZones[].ZoneName)}' --output table
  aws elbv2 describe-target-health --target-group-arn "$TG" --query 'TargetHealthDescriptions[].{Instance:Target.Id,Port:Target.Port,Etat:TargetHealth.State}' --output table
} > "$L/13-alb-target-health.log" 2>&1

echo "== auto scaling"
aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
  --query 'AutoScalingGroups[0].{ASG:AutoScalingGroupName,Min:MinSize,Max:MaxSize,Desire:DesiredCapacity,Instances:Instances[].join(` | `,[InstanceId,AvailabilityZone,LifecycleState,HealthStatus])}' \
  --output json > "$L/14-asg.log" 2>&1

echo "== web + répartition"
{
  echo "URL : $URL"
  for i in $(seq 1 10); do
    printf 'Requête %2d -> ' "$i"
    curl -s "$URL" | grep -oE 'i-[0-9a-f]{17}|us-east-1[a-f]' | paste -sd' ' -
  done
} > "$L/15-web-distribution.log" 2>&1

echo "== rds"
{
  aws rds describe-db-instances --db-instance-identifier "$DBID" \
    --query 'DBInstances[].{DB:DBInstanceIdentifier,Moteur:Engine,Classe:DBInstanceClass,Etat:DBInstanceStatus,AccesPublic:PubliclyAccessible,Chiffre:StorageEncrypted,MultiAZ:MultiAZ,SubnetGroup:DBSubnetGroup.DBSubnetGroupName}' --output table
  aws rds describe-db-instances --db-instance-identifier "$DBID" \
    --query 'DBInstances[0].DBSubnetGroup.Subnets[].{Subnet:SubnetIdentifier,AZ:SubnetAvailabilityZone.Name}' --output table
} > "$L/16-rds.log" 2>&1

echo "== sécurité DB depuis Internet"
{
  H="${DB%%:*}"
  echo "\$ nslookup $H"
  nslookup "$H" 2>/dev/null | grep -A1 "Name:" | tail -1
  echo "\$ timeout 8 bash -c '</dev/tcp/$H/3306'"
  if timeout 8 bash -c "</dev/tcp/$H/3306" 2>/dev/null; then echo "ECHEC : port 3306 joignable"; else echo "Connexion impossible (timeout) -> base NON accessible depuis Internet : OK"; fi
} > "$L/17-db-isolation.log" 2>&1

echo "== backend"
{
  SB="cloud5-tfstate-$(aws sts get-caller-identity --query Account --output text)"
  echo "\$ aws s3 ls s3://$SB --recursive"; aws s3 ls "s3://$SB" --recursive
  echo "\$ aws s3api get-bucket-versioning --bucket $SB"; aws s3api get-bucket-versioning --bucket "$SB" --output json
  echo "\$ aws s3api get-bucket-encryption --bucket $SB"; aws s3api get-bucket-encryption --bucket "$SB" --query 'ServerSideEncryptionConfiguration.Rules[0]' --output json
  echo "\$ aws s3api get-public-access-block --bucket $SB"; aws s3api get-public-access-block --bucket "$SB" --output json
} > "$L/18-backend.log" 2>&1

echo "== bucket projet"
{
  echo "\$ aws s3api get-public-access-block --bucket $BUCKET"; aws s3api get-public-access-block --bucket "$BUCKET" --output json
  echo "\$ aws s3api get-bucket-lifecycle-configuration --bucket $BUCKET"; aws s3api get-bucket-lifecycle-configuration --bucket "$BUCKET" --query 'Rules[].ID' --output json
} > "$L/19-storage.log" 2>&1
echo "terminé"
