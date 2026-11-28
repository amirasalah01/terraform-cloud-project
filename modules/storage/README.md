# Module `storage`

Bucket S3 du projet : accès public bloqué, versioning, chiffrement SSE-S3, TLS obligatoire, cycle de vie (logs → IA → expiration, backups → Glacier) et réception des logs de l'ALB.

## Utilisation

```hcl
module "storage" {
  source        = "../../modules/storage"
  project_name  = "cloud5"
  environment   = "dev"
  force_destroy = true
}
```

## Entrées

| Nom | Type | Description |
|-----|------|-------------|
| `project_name` | `string` | Préfixe de nommage des ressources. |
| `environment` | `string` | Nom de l'environnement (dev, test ou prod). |
| `force_destroy` | `bool` | Autoriser terraform destroy même si le bucket contient des objets (true en dev/test, false en prod). |
| `log_retention_days` | `number` | Durée de conservation des journaux ALB (jours). |

## Sorties

| Nom | Description |
|-----|-------------|
| `bucket_id` | Nom du bucket S3 du projet. |
| `bucket_arn` | ARN du bucket S3 du projet. |
| `alb_logs_prefix` | Préfixe utilisé par l'ALB pour ses journaux d'accès. |
