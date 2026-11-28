# Module `compute`

Launch Template Amazon Linux 2023 (IMDSv2 obligatoire, disque chiffré, user_data nginx), Auto Scaling Group sur les subnets privés avec health check ELB, instance refresh et politique Target Tracking CPU.

## Utilisation

```hcl
module "compute" {
  source                = "../../modules/compute"
  project_name          = "cloud5"
  environment           = "dev"
  app_subnet_ids        = module.network.app_subnet_ids
  app_sg_id             = module.security.app_sg_id
  target_group_arn      = module.load_balancer.target_group_arn
  instance_profile_name = "LabInstanceProfile"
  min_size              = 2
  max_size              = 4
}
```

## Entrées

| Nom | Type | Description |
|-----|------|-------------|
| `project_name` | `string` | Préfixe de nommage des ressources. |
| `environment` | `string` | Nom de l'environnement (dev, test ou prod). |
| `instance_type` | `string` | Type d'instance EC2. |
| `app_subnet_ids` | `list(string)` | Subnets privés applicatifs où l'ASG lance les instances. |
| `app_sg_id` | `string` | Security Group des instances applicatives. |
| `target_group_arn` | `string` | Target Group de l'ALB dans lequel enregistrer les instances. |
| `instance_profile_name` | `string` | Profil d'instance IAM attaché aux instances. |
| `min_size` | `number` | Nombre minimal d'instances. |
| `max_size` | `number` | Nombre maximal d'instances. |
| `desired_capacity` | `number` | Capacité souhaitée au déploiement. |
| `cpu_target` | `number` | Cible de CPU moyen (%) pour la politique de scaling. |
| `detailed_monitoring` | `bool` | Activer le monitoring CloudWatch détaillé (1 min, payant). |
| `tags` | `map(string)` | Tags propagés aux instances et volumes lancés par l'ASG. |

## Sorties

| Nom | Description |
|-----|-------------|
| `asg_name` | Nom de l'Auto Scaling Group. |
| `launch_template_id` | ID du Launch Template. |
| `ami_id` | AMI utilisée par les instances. |
