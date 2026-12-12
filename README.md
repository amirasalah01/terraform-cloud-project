# Terraform Cloud Project — Infrastructure AWS avec CI/CD

Plateforme Web hautement disponible sur AWS, décrite en **Terraform modulaire**,
déployable dans trois environnements (**dev / test / prod**), avec un **état distant
chiffré et verrouillé** et un **pipeline GitHub Actions** (fmt → init → validate → plan → apply contrôlé).

## 1. Architecture

```
                     Internet
                        │  HTTP/HTTPS
              ┌─────────▼──────────┐   VPC 10.20.0.0/16 (2 AZ)
              │ Application LB     │   subnets publics 10.20.1.0/24 · 10.20.2.0/24
              └─────────┬──────────┘   (+ NAT Gateway, Internet Gateway)
                        │  port 80 depuis SG-ALB uniquement
        ┌───────────────┴───────────────┐
   ┌────▼─────┐  Auto Scaling Group ┌────▼─────┐  subnets privés App
   │ EC2 AZ-a │  (min 2 / max 4)    │ EC2 AZ-b │  10.20.11.0/24 · 10.20.12.0/24
   └────┬─────┘                     └────┬─────┘
        └───────────────┬───────────────┘
                        │  3306 depuis SG-App uniquement
              ┌─────────▼──────────┐   subnets privés DB (sans route Internet)
              │  RDS MySQL 8.0     │   10.20.21.0/24 · 10.20.22.0/24
              └────────────────────┘
   S3 (assets, logs ALB, backups)  ·  S3 état Terraform (chiffré, versionné, .tflock)
```

Schéma détaillé : [docs/architecture.png](docs/architecture.png).

## 2. Arborescence

```
.github/workflows/terraform.yml   pipeline CI/CD
bootstrap/                        création du bucket d'état (une seule fois)
modules/  network  security  load-balancer  compute  database  storage
environments/  dev  test  prod    composition + variables + clé d'état propres
scripts/                          tf.sh, test-failover.sh, test-db-isolation.sh
docs/                             architecture, sécurité, coûts, captures
```

## 3. Prérequis

| Outil | Version |
|-------|---------|
| Terraform | ≥ 1.10 (verrou `use_lockfile`) |
| AWS CLI | v2 |
| Compte AWS | AWS Academy Learner Lab (us-east-1) ou compte classique |
| Git / GitHub | dépôt avec GitHub Actions |

## 4. Authentification (aucun secret en clair)

* **Poste local** : `aws configure` ou fichier `~/.aws/credentials` (hors dépôt).
  En Learner Lab : *AWS Details → AWS CLI → Show* puis copier dans `~/.aws/credentials`.
* **Pipeline** :
  * compte classique → **OIDC** : variable de dépôt `AWS_ROLE_ARN` (rôle IAM fédéré, aucune clé stockée) ;
  * Learner Lab (pas d'IAM) → secrets chiffrés GitHub `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN` (temporaires, 4 h).
  * variable de dépôt `TF_STATE_BUCKET` = nom du bucket d'état.
* **Base de données** : mot de passe généré par `random_password`, stocké dans **Secrets Manager** ; jamais dans Git ni dans `terraform.tfvars`.

## 5. Déploiement

```bash
# 0) Bucket d'état (une fois)
terraform -chdir=bootstrap init
terraform -chdir=bootstrap apply          # -> output state_bucket

# 1) Environnement dev
cd environments/dev
terraform init -backend-config="bucket=cloud5-tfstate-<ACCOUNT_ID>"
terraform fmt -check -recursive ../..
terraform validate
terraform plan -out=tfplan
terraform show -no-color tfplan > plan.txt
terraform apply tfplan
terraform output alb_url

# 2) Destruction après la démonstration
terraform destroy
```

Ou avec le script : `./scripts/tf.sh dev init|plan|apply|destroy`.

## 6. Modules

| Module | Rôle |
|--------|------|
| `network` | VPC, 6 subnets sur 2 AZ, IGW, NAT, routes (DB sans route Internet) |
| `security` | SG ALB / App / DB chaînés, rôle IAM EC2 moindre privilège |
| `load-balancer` | ALB, Target Group, health check `/health`, listeners, logs S3 |
| `compute` | Launch Template AL2023 + nginx, ASG multi-AZ, scaling CPU 50 % |
| `database` | RDS MySQL privé, chiffré, TLS imposé, secret dans Secrets Manager |
| `storage` | S3 privé, versioning, chiffrement, cycle de vie |

Chaque module contient `main.tf`, `variables.tf`, `outputs.tf`, `versions.tf`, `README.md`.

## 7. Variables principales

| Variable | dev | test | prod |
|----------|-----|------|------|
| `vpc_cidr` | 10.20.0.0/16 | 10.30.0.0/16 | 10.40.0.0/16 |
| `instance_type` | t3.micro | t3.micro | t3.small |
| `min_size` / `max_size` | 2 / 4 | 2 / 4 | 2 / 6 |
| `db_instance_class` | db.t3.micro | db.t3.micro | db.t3.small |
| `db_multi_az` | false | false | true |
| `single_nat_gateway` | true | true | false |

Outputs : `alb_url`, `vpc_id`, `asg_name`, `target_group_arn`, `db_endpoint`, `db_secret_arn`, `s3_bucket`.

## 8. CI/CD

| Événement | Jobs |
|-----------|------|
| Pull Request → `main` | fmt -check, validate ×3, plan dev/test/prod (artefact + résumé) |
| Push sur `main` (protégée) | plan + **apply dev** automatique |
| `workflow_dispatch` | plan / apply / destroy d'un env. ; **test & prod : approbation manuelle** (GitHub Environments → Required reviewers) |

## 9. Coûts (us-east-1, environnement dev, estimation)

| Ressource | Prix horaire | ≈ / mois |
|-----------|-------------|----------|
| NAT Gateway (×1) + IP publique | 0,045 $ + 0,005 $ | 36 $ |
| ALB | 0,0225 $ + LCU | 18 $ |
| 2 × EC2 t3.micro | 2 × 0,0104 $ | 15 $ |
| RDS db.t3.micro + 20 Go gp3 | 0,017 $ | 15 $ |
| S3, Secrets Manager, logs | — | < 2 $ |
| **Total dev** | **≈ 0,12 $/h** | **≈ 86 $** |

Prod (2 NAT, t3.small, RDS Multi-AZ db.t3.small) ≈ 210 $/mois. **Détruire dev/test après la démo.**

## 10. Limites connues

* Learner Lab : pas de rôle IAM personnalisé (→ `LabInstanceProfile`), pas d'OIDC, session de 4 h.
* Pas de nom de domaine → pas de certificat ACM → HTTP uniquement (HTTPS prêt via `certificate_arn`).
* L'état du bootstrap reste local (il ne contient qu'un bucket).

## 11. Dépannage

| Symptôme | Cause / solution |
|----------|------------------|
| `InvalidClientTokenId` | Session Learner Lab expirée → recopier les credentials |
| `Error acquiring the state lock` | Un autre plan tourne ; sinon `terraform force-unlock <ID>` |
| Target Group *unhealthy* | user_data en cours (≈ 2 min) ou NAT absente → vérifier route 0.0.0.0/0 |
| `BucketNotEmpty` au destroy | `force_destroy = false` en prod : vider le bucket avant |
| `iam:CreateRole` refusé | Learner Lab → `create_iam_role = false` |

## 12. Auteur

**Amira Salah** — élève ingénieure Cloud Computing & Réseaux, EPI Digital School (Sousse).
Projet du module « Terraform et CI/CD », encadré par M. Ridha Azizi.

[LinkedIn](https://www.linkedin.com/in/amira-salah-940086265) · [GitHub](https://github.com/amirasalah01)
