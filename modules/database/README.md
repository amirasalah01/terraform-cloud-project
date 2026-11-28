# Module `database`

RDS MySQL 8.0 dans un DB Subnet Group privé : non public, stockage chiffré, TLS imposé (require_secure_transport), mot de passe généré par random_password et stocké dans Secrets Manager.

## Utilisation

```hcl
module "database" {
  source            = "../../modules/database"
  project_name      = "cloud5"
  environment       = "dev"
  db_subnet_ids     = module.network.db_subnet_ids
  db_sg_id          = module.security.db_sg_id
  db_instance_class = "db.t3.micro"
}
```

## Entrées

| Nom | Type | Description |
|-----|------|-------------|
| `project_name` | `string` | Préfixe de nommage des ressources. |
| `environment` | `string` | Nom de l'environnement (dev, test ou prod). |
| `db_subnet_ids` | `list(string)` | Subnets privés dédiés à la base (au moins 2 AZ). |
| `db_sg_id` | `string` | Security Group de la base de données. |
| `db_instance_class` | `string` | Classe d'instance RDS. |
| `engine_version` | `string` | Version majeure.mineure de MySQL. |
| `allocated_storage` | `number` | Stockage alloué (Go). |
| `db_name` | `string` | Nom de la base initiale. |
| `db_username` | `string` | Nom de l'utilisateur administrateur (le mot de passe est généré). |
| `multi_az` | `bool` | Déployer une réplique synchrone dans une seconde AZ (prod). |
| `backup_retention_days` | `number` | Durée de rétention des sauvegardes automatiques (0 = désactivé). |
| `deletion_protection` | `bool` | Empêcher la suppression de la base (true en prod). |
| `skip_final_snapshot` | `bool` | Ne pas créer de snapshot final à la destruction (true en dev/test). |
| `secret_recovery_window_days` | `number` | Fenêtre de récupération du secret après suppression (0 = suppression immédiate). |

## Sorties

| Nom | Description |
|-----|-------------|
| `db_endpoint` | Point de terminaison privé de la base (host:port). |
| `db_address` | Nom DNS privé de la base. |
| `db_identifier` | Identifiant de l'instance RDS. |
| `db_secret_arn` | ARN du secret Secrets Manager contenant les identifiants. |
