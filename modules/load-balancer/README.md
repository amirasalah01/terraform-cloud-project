# Module `load-balancer`

Application Load Balancer public, Target Group HTTP avec health check sur /health, listener HTTP (redirection vers HTTPS si un certificat ACM est fourni), journaux d'accès vers S3.

## Utilisation

```hcl
module "load_balancer" {
  source            = "../../modules/load-balancer"
  project_name      = "cloud5"
  environment       = "dev"
  vpc_id            = module.network.vpc_id
  public_subnet_ids = module.network.public_subnet_ids
  alb_sg_id         = module.security.alb_sg_id
  health_check_path = "/health"
}
```

## Entrées

| Nom | Type | Description |
|-----|------|-------------|
| `project_name` | `string` | Préfixe de nommage des ressources. |
| `environment` | `string` | Nom de l'environnement (dev, test ou prod). |
| `vpc_id` | `string` | ID du VPC. |
| `public_subnet_ids` | `list(string)` | Subnets publics où placer l'ALB (au moins 2 AZ). |
| `alb_sg_id` | `string` | Security Group à associer à l'ALB. |
| `app_port` | `number` | Port des instances cibles. |
| `health_check_path` | `string` | Chemin HTTP utilisé par le health check du Target Group. |
| `certificate_arn` | `string` | ARN d'un certificat ACM. Vide = pas de listener HTTPS (aucun domaine disponible). |
| `access_logs_bucket` | `string` | Bucket S3 recevant les journaux d'accès de l'ALB (vide = désactivé). |
| `access_logs_prefix` | `string` | Préfixe des journaux d'accès dans le bucket. |
| `enable_deletion_protection` | `bool` | Protection contre la suppression de l'ALB (true recommandé en prod). |

## Sorties

| Nom | Description |
|-----|-------------|
| `alb_dns_name` | Nom DNS public de l'ALB. |
| `alb_arn` | ARN de l'ALB. |
| `alb_arn_suffix` | Suffixe ARN de l'ALB (métriques CloudWatch). |
| `target_group_arn` | ARN du Target Group (utilisé par l'Auto Scaling Group). |
| `target_group_arn_suffix` | Suffixe ARN du Target Group (métriques CloudWatch). |
