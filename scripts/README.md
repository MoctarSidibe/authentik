# Authentik IAM - Scripts de déploiement

## Scripts disponibles

### 1. `deploy.sh` - Déploiement automatique
Script principal pour déployer Authentik IAM sur un serveur Hetzner Ubuntu.

### 2. `backup.sh` - Sauvegarde de la base de données
Script pour sauvegarder automatiquement la base de données PostgreSQL.

### 3. `restore.sh` - Restauration
Script pour restaurer une sauvegarde de la base de données.

### 4. `update.sh` - Mise à jour
Script pour mettre à jour l'application avec les dernières modifications.

### 5. `monitor.sh` - Monitoring
Script pour surveiller les ressources du serveur et les services.

## Utilisation

```bash
# Rendre les scripts exécutables
chmod +x scripts/*.sh

# Déploiement initial
./scripts/deploy.sh

# Sauvegarde manuelle
./scripts/backup.sh

# Mise à jour
./scripts/update.sh

# Monitoring
./scripts/monitor.sh
```

## Configuration

Tous les scripts utilisent les variables d'environnement définies dans le fichier `.env`. Assurez-vous de configurer correctement :

- `DATABASE_URL`
- `SECRET_KEY`
- `ALLOWED_HOSTS`
- `EMAIL_*` (pour les notifications)

## Logs

Les scripts génèrent des logs dans le répertoire `logs/` pour faciliter le débogage et le suivi des opérations.
