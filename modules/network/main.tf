###############################################################################
# Module network
# VPC multi-AZ : 2 subnets publics (ALB / NAT), 2 subnets privés applicatifs,
# 2 subnets privés base de données, Internet Gateway et NAT Gateway(s).
###############################################################################

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  # Une entrée par AZ : index => AZ. Sert de clé stable aux for_each.
  az_map = { for idx, az in var.availability_zones : tostring(idx) => az }

  # Une seule NAT (dev/test, économique) ou une NAT par AZ (prod, haute dispo).
  nat_keys = var.single_nat_gateway ? ["0"] : keys(local.az_map)
}

resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "${local.name_prefix}-vpc" }
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = { Name = "${local.name_prefix}-igw" }
}

# --------------------------------------------------------------------------- #
# Subnets
# --------------------------------------------------------------------------- #
resource "aws_subnet" "public" {
  for_each = local.az_map

  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.public_subnet_cidrs[tonumber(each.key)]
  availability_zone       = each.value
  map_public_ip_on_launch = false # aucune IP publique automatique

  tags = {
    Name = "${local.name_prefix}-public-${substr(each.value, -1, 1)}"
    Tier = "public"
  }
}

resource "aws_subnet" "app" {
  for_each = local.az_map

  vpc_id            = aws_vpc.this.id
  cidr_block        = var.app_subnet_cidrs[tonumber(each.key)]
  availability_zone = each.value

  tags = {
    Name = "${local.name_prefix}-app-${substr(each.value, -1, 1)}"
    Tier = "private-app"
  }
}

resource "aws_subnet" "db" {
  for_each = local.az_map

  vpc_id            = aws_vpc.this.id
  cidr_block        = var.db_subnet_cidrs[tonumber(each.key)]
  availability_zone = each.value

  tags = {
    Name = "${local.name_prefix}-db-${substr(each.value, -1, 1)}"
    Tier = "private-db"
  }
}

# --------------------------------------------------------------------------- #
# Sortie contrôlée des subnets privés : NAT Gateway
# --------------------------------------------------------------------------- #
resource "aws_eip" "nat" {
  for_each = toset(local.nat_keys)

  domain = "vpc"

  tags = { Name = "${local.name_prefix}-nat-eip-${each.key}" }

  depends_on = [aws_internet_gateway.this]
}

resource "aws_nat_gateway" "this" {
  for_each = toset(local.nat_keys)

  allocation_id = aws_eip.nat[each.key].id
  subnet_id     = aws_subnet.public[each.key].id

  tags = { Name = "${local.name_prefix}-nat-${each.key}" }

  depends_on = [aws_internet_gateway.this]
}

# --------------------------------------------------------------------------- #
# Tables de routage
# --------------------------------------------------------------------------- #
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = { Name = "${local.name_prefix}-rt-public" }
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

# Une table privée par AZ : chaque AZ sort par "sa" NAT (ou la NAT unique).
resource "aws_route_table" "app" {
  for_each = local.az_map

  vpc_id = aws_vpc.this.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.this[var.single_nat_gateway ? "0" : each.key].id
  }

  tags = { Name = "${local.name_prefix}-rt-app-${substr(each.value, -1, 1)}" }
}

resource "aws_route_table_association" "app" {
  for_each = aws_subnet.app

  subnet_id      = each.value.id
  route_table_id = aws_route_table.app[each.key].id
}

# Les subnets DB n'ont AUCUNE route vers Internet (ni IGW ni NAT).
resource "aws_route_table" "db" {
  vpc_id = aws_vpc.this.id

  tags = { Name = "${local.name_prefix}-rt-db" }
}

resource "aws_route_table_association" "db" {
  for_each = aws_subnet.db

  subnet_id      = each.value.id
  route_table_id = aws_route_table.db.id
}
