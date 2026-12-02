\# Exceptions de sécurité (risques acceptés)



Le pipeline `security.yml` (Trivy + Checkov) bloque toute alerte CRITICAL.

Les exceptions ci-dessous sont volontaires, justifiées et tracées dans le code

par un commentaire `#trivy:ignore:<ID>` placé au-dessus de la ressource.



| ID Trivy | Ressource | Justification | Mesure compensatoire | Action future |

|----------|-----------|---------------|----------------------|---------------|

| AWS-0054 | `modules/load-balancer` — `aws\_lb\_listener.http` | Pas de nom de domaine ni de certificat ACM dans AWS Academy Learner Lab. | Le module bascule automatiquement en redirection HTTP→HTTPS dès qu'un `certificate\_arn` est fourni. Application de démonstration sans données sensibles. | Fournir un certificat ACM en production. |

| AWS-0104 | `modules/security` — `app\_https` (443 sortant) | Les instances privées doivent joindre SSM et les dépôts de paquets. | Sortie uniquement via la NAT Gateway ; aucune entrée depuis Internet (SG App n'accepte que le SG ALB). | Remplacer par des VPC Endpoints (S3 Gateway, SSM Interface) et supprimer la règle. |

| AWS-0104 | `modules/security` — `app\_http` (80 sortant) | `dnf install nginx` dans le user\_data au démarrage. | Idem : NAT uniquement, pas d'IP publique sur les instances. | Utiliser une AMI pré-construite (Packer) contenant nginx. |



\## Alertes HIGH / MEDIUM (non bloquantes)



Elles restent visibles dans l'onglet \*\*Security → Code scanning\*\* et dans l'artefact `trivy-report`.

Exemples : rétention des sauvegardes RDS à 1 jour en dev (coût Learner Lab),

VPC Flow Logs désactivés, chiffrement S3 avec clé AWS (SSE-S3) plutôt qu'une clé KMS client.

Une partie des alertes S3 sont des faux positifs : le bucket est créé via AWS CLI

(contournement SCP Learner Lab), donc Trivy ne relie pas les ressources

`public\_access\_block` / `versioning` / `encryption` au bucket.



\## Sécurité de la chaîne d'approvisionnement CI/CD



`aquasecurity/trivy-action` est épinglée en \*\*v0.36.0\*\* (release immuable), suite à

l'incident de mars 2026 où la plupart des tags de l'action ont été détournés.

Bonne pratique visée : épingler chaque action GitHub par SHA de commit.

