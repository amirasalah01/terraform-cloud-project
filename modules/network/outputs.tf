output "vpc_id" {
  description = "Identifiant du VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "Bloc CIDR du VPC."
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "IDs des subnets publics (ALB, NAT)."
  value       = [for s in aws_subnet.public : s.id]
}

output "app_subnet_ids" {
  description = "IDs des subnets privés applicatifs (instances EC2)."
  value       = [for s in aws_subnet.app : s.id]
}

output "db_subnet_ids" {
  description = "IDs des subnets privés base de données (RDS)."
  value       = [for s in aws_subnet.db : s.id]
}

output "nat_gateway_public_ips" {
  description = "IP publiques des NAT Gateways (sortie Internet des instances privées)."
  value       = [for e in aws_eip.nat : e.public_ip]
}
