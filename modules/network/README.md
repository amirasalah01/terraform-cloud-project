# Module `network`

VPC multi-AZ, 2 subnets publics, 2 subnets privés applicatifs, 2 subnets privés base de données, Internet Gateway, NAT Gateway (une seule ou une par AZ) et tables de routage. Les subnets DB n'ont aucune route vers Internet.

## Utilisation

```hcl
module "network" {
  source              = "../../modules/network"
  project_name        = "cloud5"
  environment         = "dev"
  vpc_cidr            = "10.20.0.0/16"
  availability_zones  = ["us-east-1a", "us-east-1b"]
  public_subnet_cidrs = ["10.20.1.0/24", "10.20.2.0/24"]
  app_subnet_cidrs    = ["10.20.11.0/24", "10.20.12.0/24"]
  db_subnet_cidrs     = ["10.20.21.0/24", "10.20.22.0/24"]
  single_nat_gateway  = true
}
```

## Entrées

| Nom | Type | Description |
|-----|------|-------------|
| `project_name` | `string` | Préfixe de nommage des ressources (ex : cloud5). |
| `environment` | `string` | Nom de l'environnement (dev, test ou prod). |
| `vpc_cidr` | `string` | Bloc CIDR principal du VPC. |
| `availability_zones` | `list(string)` | Liste des zones de disponibilité utilisées (au moins 2). |
| `public_subnet_cidrs` | `list(string)` | CIDR des subnets publics (un par AZ, même ordre que availability_zones). |
| `app_subnet_cidrs` | `list(string)` | CIDR des subnets privés applicatifs (un par AZ). |
| `db_subnet_cidrs` | `list(string)` | CIDR des subnets privés base de données (un par AZ). |
| `single_nat_gateway` | `bool` | true = une seule NAT Gateway (économique, dev/test) ; false = une NAT par AZ (prod). |

## Sorties

| Nom | Description |
|-----|-------------|
| `vpc_id` | Identifiant du VPC. |
| `vpc_cidr` | Bloc CIDR du VPC. |
| `public_subnet_ids` | IDs des subnets publics (ALB, NAT). |
| `app_subnet_ids` | IDs des subnets privés applicatifs (instances EC2). |
| `db_subnet_ids` | IDs des subnets privés base de données (RDS). |
| `nat_gateway_public_ips` | IP publiques des NAT Gateways (sortie Internet des instances privées). |
