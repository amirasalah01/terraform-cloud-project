# Module `security`

Security Groups chaînés (Internet → ALB → App → DB) et rôle IAM EC2 au moindre privilège (SSM + lecture S3 sur le préfixe app/). En Learner Lab, create_iam_role = false.

## Utilisation

```hcl
module "security" {
  source          = "../../modules/security"
  project_name    = "cloud5"
  environment     = "dev"
  vpc_id          = module.network.vpc_id
  create_iam_role = false
  s3_bucket_arn   = module.storage.bucket_arn
}
```

## Entrées

| Nom | Type | Description |
|-----|------|-------------|
| `project_name` | `string` | Préfixe de nommage des ressources. |
| `environment` | `string` | Nom de l'environnement (dev, test ou prod). |
| `vpc_id` | `string` | ID du VPC dans lequel créer les Security Groups. |
| `app_port` | `number` | Port d'écoute de l'application sur les instances. |
| `db_port` | `number` | Port de la base de données (3306 pour MySQL). |
| `allowed_http_cidrs` | `list(string)` | Plages autorisées à joindre l'ALB en HTTP/HTTPS. |
| `create_iam_role` | `bool` | Créer le rôle IAM EC2 du projet. Mettre false en AWS Academy Learner Lab (création IAM interdite). |
| `s3_bucket_arn` | `string` | ARN du bucket S3 auquel les instances ont un accès en lecture (préfixe app/). |

## Sorties

| Nom | Description |
|-----|-------------|
| `alb_sg_id` | ID du Security Group de l'ALB. |
| `app_sg_id` | ID du Security Group des instances applicatives. |
| `db_sg_id` | ID du Security Group de la base de données. |
| `instance_profile_name` | Nom du profil d'instance créé (null si create_iam_role = false). |
