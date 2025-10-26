# Authentik IAM - Guide de déploiement sur Hetzner Ubuntu

## 📋 Table des matières

1. [Introduction](#introduction)
2. [Prérequis](#prérequis)
3. [Configuration du serveur Hetzner](#configuration-du-serveur-hetzner)
4. [Installation des dépendances](#installation-des-dépendances)
5. [Configuration de l'application](#configuration-de-lapplication)
6. [Déploiement avec Docker](#déploiement-avec-docker)
7. [Configuration de la base de données](#configuration-de-la-base-de-données)
8. [Configuration du reverse proxy](#configuration-du-reverse-proxy)
9. [Sécurisation du serveur](#sécurisation-du-serveur)
10. [Monitoring et logs](#monitoring-et-logs)
11. [Sauvegarde et maintenance](#sauvegarde-et-maintenance)
12. [Dépannage](#dépannage)

## Introduction

Ce guide vous accompagne dans le déploiement d'Authentik IAM sur un serveur Ubuntu de Hetzner Cloud. Nous utiliserons Docker Compose pour simplifier le déploiement et Nginx comme reverse proxy.

### Architecture de déploiement

```
Internet → Nginx (Port 80/443) → Docker Compose → Authentik IAM
                                    ├── PostgreSQL
                                    ├── Redis
                                    ├── Web App
                                    └── Celery Worker
```

## Prérequis

- Serveur Hetzner Cloud Ubuntu 22.04 LTS
- Accès root ou utilisateur avec sudo
- Nom de domaine configuré (optionnel mais recommandé)
- Certificat SSL (Let's Encrypt recommandé)

### Spécifications recommandées

- **CPU** : 2 vCPU minimum
- **RAM** : 4 GB minimum
- **Stockage** : 20 GB SSD minimum
- **Réseau** : IPv4 public

## Configuration du serveur Hetzner

### 1. Connexion au serveur

```bash
# Connexion SSH
ssh root@votre-serveur-ip

# Ou avec un utilisateur
ssh utilisateur@votre-serveur-ip
```

### 2. Mise à jour du système

```bash
# Mise à jour des paquets
sudo apt update && sudo apt upgrade -y

# Installation des outils essentiels
sudo apt install -y curl wget git vim htop unzip
```

### 3. Configuration du firewall

```bash
# Installation d'UFW
sudo apt install -y ufw

# Configuration des règles
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow ssh
sudo ufw allow 80
sudo ufw allow 443

# Activation du firewall
sudo ufw enable

# Vérification du statut
sudo ufw status
```

## Installation des dépendances

### 1. Installation de Docker

```bash
# Suppression des anciennes versions
sudo apt remove -y docker docker-engine docker.io containerd runc

# Installation des dépendances
sudo apt install -y apt-transport-https ca-certificates curl gnupg lsb-release

# Ajout de la clé GPG Docker
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg

# Ajout du repository Docker
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# Mise à jour des paquets
sudo apt update

# Installation de Docker
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

# Vérification de l'installation
sudo docker --version
sudo docker compose version
```

### 2. Configuration de Docker

```bash
# Ajout de l'utilisateur au groupe docker
sudo usermod -aG docker $USER

# Redémarrage du service Docker
sudo systemctl enable docker
sudo systemctl start docker

# Vérification du statut
sudo systemctl status docker
```

### 3. Installation de Nginx

```bash
# Installation de Nginx
sudo apt install -y nginx

# Démarrage et activation
sudo systemctl enable nginx
sudo systemctl start nginx

# Vérification du statut
sudo systemctl status nginx
```

### 4. Installation de Certbot (pour SSL)

```bash
# Installation de Certbot
sudo apt install -y certbot python3-certbot-nginx
```

## Configuration de l'application

### 1. Cloner le repository

```bash
# Création du répertoire de l'application
sudo mkdir -p /opt/authentik
sudo chown $USER:$USER /opt/authentik
cd /opt/authentik

# Clonage du repository
git clone https://github.com/MoctarSidibe/authentik.git .

# Vérification des fichiers
ls -la
```

### 2. Configuration de l'environnement

```bash
# Copie du fichier d'environnement
cp env.example .env

# Édition du fichier de configuration
nano .env
```

**Configuration recommandée pour la production** :

```bash
# Environment Configuration
DEBUG=False
SECRET_KEY=votre-clé-secrète-très-longue-et-complexe-ici
ALLOWED_HOSTS=votre-domaine.com,www.votre-domaine.com,votre-ip-serveur

# Database Configuration
DATABASE_URL=postgresql://authentik:mot_de_passe_complexe@db:5432/authentik_db

# Redis Configuration
REDIS_URL=redis://redis:6379/0

# Email Configuration
EMAIL_BACKEND=django.core.mail.backends.smtp.EmailBackend
EMAIL_HOST=smtp.gmail.com
EMAIL_PORT=587
EMAIL_USE_TLS=True
EMAIL_HOST_USER=votre-email@gmail.com
EMAIL_HOST_PASSWORD=votre-mot-de-passe-application

# Celery Configuration
CELERY_BROKER_URL=redis://redis:6379/0
CELERY_RESULT_BACKEND=redis://redis:6379/0

# Security Settings
CORS_ALLOWED_ORIGINS=https://votre-domaine.com,https://www.votre-domaine.com
CORS_ALLOW_CREDENTIALS=True

# File Storage
USE_S3=False
AWS_ACCESS_KEY_ID=
AWS_SECRET_ACCESS_KEY=
AWS_STORAGE_BUCKET_NAME=
AWS_S3_REGION_NAME=eu-central-1

# Logging
LOG_LEVEL=INFO
LOG_FILE=logs/authentik.log

# Rate Limiting
RATE_LIMIT_ENABLED=True
RATE_LIMIT_REQUESTS_PER_MINUTE=60

# Frontend URL
FRONTEND_URL=https://votre-domaine.com
```

### 3. Génération de la clé secrète

```bash
# Génération d'une clé secrète sécurisée
python3 -c "from django.core.management.utils import get_random_secret_key; print(get_random_secret_key())"
```

Copiez la clé générée dans le fichier `.env` à la place de `votre-clé-secrète-très-longue-et-complexe-ici`.

## Déploiement avec Docker

### 1. Configuration Docker Compose pour la production

Créez un fichier `docker-compose.prod.yml` :

```yaml
version: '3.8'

services:
  db:
    image: postgres:15
    environment:
      POSTGRES_DB: authentik_db
      POSTGRES_USER: authentik
      POSTGRES_PASSWORD: mot_de_passe_complexe
    volumes:
      - postgres_data:/var/lib/postgresql/data
    restart: unless-stopped
    networks:
      - authentik_network

  redis:
    image: redis:7-alpine
    volumes:
      - redis_data:/data
    restart: unless-stopped
    networks:
      - authentik_network

  web:
    build: .
    command: >
      sh -c "python manage.py migrate &&
             python manage.py collectstatic --noinput &&
             gunicorn --bind 0.0.0.0:8000 --workers 3 authentik.wsgi:application"
    volumes:
      - static_volume:/app/staticfiles
      - media_volume:/app/media
      - logs_volume:/app/logs
    environment:
      - DEBUG=False
      - DATABASE_URL=postgresql://authentik:mot_de_passe_complexe@db:5432/authentik_db
      - REDIS_URL=redis://redis:6379/0
    depends_on:
      - db
      - redis
    restart: unless-stopped
    networks:
      - authentik_network

  celery:
    build: .
    command: celery -A authentik worker -l info --concurrency=2
    volumes:
      - logs_volume:/app/logs
    environment:
      - DEBUG=False
      - DATABASE_URL=postgresql://authentik:mot_de_passe_complexe@db:5432/authentik_db
      - REDIS_URL=redis://redis:6379/0
    depends_on:
      - db
      - redis
    restart: unless-stopped
    networks:
      - authentik_network

  celery-beat:
    build: .
    command: celery -A authentik beat -l info
    volumes:
      - logs_volume:/app/logs
    environment:
      - DEBUG=False
      - DATABASE_URL=postgresql://authentik:mot_de_passe_complexe@db:5432/authentik_db
      - REDIS_URL=redis://redis:6379/0
    depends_on:
      - db
      - redis
    restart: unless-stopped
    networks:
      - authentik_network

volumes:
  postgres_data:
  redis_data:
  static_volume:
  media_volume:
  logs_volume:

networks:
  authentik_network:
    driver: bridge
```

### 2. Construction et démarrage des services

```bash
# Construction des images
docker compose -f docker-compose.prod.yml build

# Démarrage des services
docker compose -f docker-compose.prod.yml up -d

# Vérification du statut
docker compose -f docker-compose.prod.yml ps
```

### 3. Création du superutilisateur

```bash
# Création du superutilisateur
docker compose -f docker-compose.prod.yml exec web python manage.py createsuperuser

# Suivez les instructions pour créer le compte administrateur
```

### 4. Vérification du déploiement

```bash
# Vérification des logs
docker compose -f docker-compose.prod.yml logs web

# Test de l'application
curl http://localhost:8000
```

## Configuration de la base de données

### 1. Sauvegarde automatique

Créez un script de sauvegarde `/opt/authentik/scripts/backup.sh` :

```bash
#!/bin/bash

# Configuration
BACKUP_DIR="/opt/authentik/backups"
DATE=$(date +%Y%m%d_%H%M%S)
DB_NAME="authentik_db"

# Création du répertoire de sauvegarde
mkdir -p $BACKUP_DIR

# Sauvegarde de la base de données
docker compose -f docker-compose.prod.yml exec -T db pg_dump -U authentik $DB_NAME > $BACKUP_DIR/db_backup_$DATE.sql

# Compression de la sauvegarde
gzip $BACKUP_DIR/db_backup_$DATE.sql

# Suppression des sauvegardes anciennes (plus de 7 jours)
find $BACKUP_DIR -name "db_backup_*.sql.gz" -mtime +7 -delete

echo "Sauvegarde terminée: db_backup_$DATE.sql.gz"
```

```bash
# Rendre le script exécutable
chmod +x /opt/authentik/scripts/backup.sh

# Test du script
/opt/authentik/scripts/backup.sh
```

### 2. Configuration de la tâche cron

```bash
# Édition du crontab
crontab -e

# Ajout de la tâche de sauvegarde quotidienne
0 2 * * * /opt/authentik/scripts/backup.sh >> /opt/authentik/logs/backup.log 2>&1
```

## Configuration du reverse proxy

### 1. Configuration Nginx

Créez le fichier `/etc/nginx/sites-available/authentik` :

```nginx
server {
    listen 80;
    server_name votre-domaine.com www.votre-domaine.com;
    
    # Redirection vers HTTPS
    return 301 https://$server_name$request_uri;
}

server {
    listen 443 ssl http2;
    server_name votre-domaine.com www.votre-domaine.com;

    # Configuration SSL
    ssl_certificate /etc/letsencrypt/live/votre-domaine.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/votre-domaine.com/privkey.pem;
    
    # Configuration SSL sécurisée
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers ECDHE-RSA-AES256-GCM-SHA512:DHE-RSA-AES256-GCM-SHA512:ECDHE-RSA-AES256-GCM-SHA384:DHE-RSA-AES256-GCM-SHA384;
    ssl_prefer_server_ciphers off;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 10m;

    # Headers de sécurité
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
    add_header X-Content-Type-Options nosniff;
    add_header X-Frame-Options DENY;
    add_header X-XSS-Protection "1; mode=block";

    # Configuration des logs
    access_log /var/log/nginx/authentik_access.log;
    error_log /var/log/nginx/authentik_error.log;

    # Taille maximale des uploads
    client_max_body_size 10M;

    # Proxy vers l'application Django
    location / {
        proxy_pass http://127.0.0.1:8000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header X-Forwarded-Host $host;
        proxy_set_header X-Forwarded-Port $server_port;
        
        # Timeouts
        proxy_connect_timeout 60s;
        proxy_send_timeout 60s;
        proxy_read_timeout 60s;
    }

    # Gestion des fichiers statiques
    location /static/ {
        alias /opt/authentik/staticfiles/;
        expires 1y;
        add_header Cache-Control "public, immutable";
    }

    # Gestion des fichiers média
    location /media/ {
        alias /opt/authentik/media/;
        expires 1y;
        add_header Cache-Control "public";
    }

    # Gestion des fichiers de logs
    location /logs/ {
        alias /opt/authentik/logs/;
        autoindex on;
    }
}
```

### 2. Activation du site

```bash
# Activation du site
sudo ln -s /etc/nginx/sites-available/authentik /etc/nginx/sites-enabled/

# Suppression du site par défaut
sudo rm /etc/nginx/sites-enabled/default

# Test de la configuration
sudo nginx -t

# Rechargement de Nginx
sudo systemctl reload nginx
```

### 3. Configuration SSL avec Let's Encrypt

```bash
# Arrêt temporaire de Nginx
sudo systemctl stop nginx

# Génération du certificat SSL
sudo certbot certonly --standalone -d votre-domaine.com -d www.votre-domaine.com

# Redémarrage de Nginx
sudo systemctl start nginx

# Test du renouvellement automatique
sudo certbot renew --dry-run

# Configuration du renouvellement automatique
echo "0 12 * * * /usr/bin/certbot renew --quiet" | sudo crontab -
```

## Sécurisation du serveur

### 1. Configuration SSH

```bash
# Édition du fichier SSH
sudo nano /etc/ssh/sshd_config

# Modifications recommandées :
# Port 2222
# PermitRootLogin no
# PasswordAuthentication no
# PubkeyAuthentication yes
# MaxAuthTries 3
# ClientAliveInterval 300
# ClientAliveCountMax 2

# Redémarrage du service SSH
sudo systemctl restart ssh
```

### 2. Configuration du fail2ban

```bash
# Installation de fail2ban
sudo apt install -y fail2ban

# Configuration pour SSH
sudo nano /etc/fail2ban/jail.local
```

Contenu du fichier :

```ini
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 3

[sshd]
enabled = true
port = ssh
logpath = /var/log/auth.log
maxretry = 3

[nginx-http-auth]
enabled = true
filter = nginx-http-auth
port = http,https
logpath = /var/log/nginx/error.log
maxretry = 3
```

```bash
# Démarrage de fail2ban
sudo systemctl enable fail2ban
sudo systemctl start fail2ban

# Vérification du statut
sudo fail2ban-client status
```

### 3. Configuration des mises à jour automatiques

```bash
# Installation d'unattended-upgrades
sudo apt install -y unattended-upgrades

# Configuration
sudo dpkg-reconfigure -plow unattended-upgrades

# Vérification de la configuration
sudo cat /etc/apt/apt.conf.d/50unattended-upgrades
```

## Monitoring et logs

### 1. Configuration des logs

```bash
# Création du répertoire de logs
sudo mkdir -p /opt/authentik/logs
sudo chown $USER:$USER /opt/authentik/logs

# Configuration de la rotation des logs
sudo nano /etc/logrotate.d/authentik
```

Contenu du fichier :

```
/opt/authentik/logs/*.log {
    daily
    missingok
    rotate 30
    compress
    delaycompress
    notifempty
    create 644 $USER $USER
    postrotate
        docker compose -f /opt/authentik/docker-compose.prod.yml restart web
    endscript
}
```

### 2. Monitoring avec htop

```bash
# Installation de htop
sudo apt install -y htop

# Utilisation
htop
```

### 3. Monitoring des ressources

Créez un script de monitoring `/opt/authentik/scripts/monitor.sh` :

```bash
#!/bin/bash

# Configuration
LOG_FILE="/opt/authentik/logs/monitor.log"
DATE=$(date '+%Y-%m-%d %H:%M:%S')

# Fonction de logging
log() {
    echo "[$DATE] $1" >> $LOG_FILE
}

# Vérification de l'espace disque
DISK_USAGE=$(df -h / | awk 'NR==2 {print $5}' | sed 's/%//')
if [ $DISK_USAGE -gt 80 ]; then
    log "ALERTE: Utilisation disque élevée: ${DISK_USAGE}%"
fi

# Vérification de la mémoire
MEM_USAGE=$(free | awk 'NR==2{printf "%.0f", $3*100/$2}')
if [ $MEM_USAGE -gt 80 ]; then
    log "ALERTE: Utilisation mémoire élevée: ${MEM_USAGE}%"
fi

# Vérification des services Docker
if ! docker compose -f /opt/authentik/docker-compose.prod.yml ps | grep -q "Up"; then
    log "ALERTE: Services Docker non démarrés"
fi

# Vérification de Nginx
if ! systemctl is-active --quiet nginx; then
    log "ALERTE: Nginx non actif"
fi

log "Monitoring terminé"
```

```bash
# Rendre le script exécutable
chmod +x /opt/authentik/scripts/monitor.sh

# Ajout à la crontab (toutes les 5 minutes)
echo "*/5 * * * * /opt/authentik/scripts/monitor.sh" | crontab -
```

## Sauvegarde et maintenance

### 1. Script de sauvegarde complète

Créez `/opt/authentik/scripts/full_backup.sh` :

```bash
#!/bin/bash

# Configuration
BACKUP_DIR="/opt/authentik/backups"
DATE=$(date +%Y%m%d_%H%M%S)
APP_DIR="/opt/authentik"

# Création du répertoire de sauvegarde
mkdir -p $BACKUP_DIR

# Sauvegarde de la base de données
docker compose -f docker-compose.prod.yml exec -T db pg_dump -U authentik authentik_db > $BACKUP_DIR/db_backup_$DATE.sql

# Sauvegarde des fichiers de l'application
tar -czf $BACKUP_DIR/app_backup_$DATE.tar.gz -C $APP_DIR \
    --exclude='backups' \
    --exclude='logs' \
    --exclude='staticfiles' \
    --exclude='media' \
    --exclude='.git' \
    .

# Sauvegarde des fichiers média
tar -czf $BACKUP_DIR/media_backup_$DATE.tar.gz -C $APP_DIR media/

# Compression de la sauvegarde de la base de données
gzip $BACKUP_DIR/db_backup_$DATE.sql

# Suppression des sauvegardes anciennes (plus de 7 jours)
find $BACKUP_DIR -name "*.tar.gz" -mtime +7 -delete
find $BACKUP_DIR -name "db_backup_*.sql.gz" -mtime +7 -delete

echo "Sauvegarde complète terminée: $DATE"
```

### 2. Script de restauration

Créez `/opt/authentik/scripts/restore.sh` :

```bash
#!/bin/bash

# Configuration
BACKUP_DIR="/opt/authentik/backups"
APP_DIR="/opt/authentik"

# Vérification des arguments
if [ $# -ne 1 ]; then
    echo "Usage: $0 <date_backup>"
    echo "Exemple: $0 20240101_120000"
    exit 1
fi

BACKUP_DATE=$1

# Vérification de l'existence des fichiers de sauvegarde
if [ ! -f "$BACKUP_DIR/db_backup_${BACKUP_DATE}.sql.gz" ]; then
    echo "Erreur: Fichier de sauvegarde de la base de données non trouvé"
    exit 1
fi

if [ ! -f "$BACKUP_DIR/app_backup_${BACKUP_DATE}.tar.gz" ]; then
    echo "Erreur: Fichier de sauvegarde de l'application non trouvé"
    exit 1
fi

echo "Restauration en cours..."

# Arrêt des services
docker compose -f docker-compose.prod.yml down

# Restauration de la base de données
gunzip -c $BACKUP_DIR/db_backup_${BACKUP_DATE}.sql.gz | \
    docker compose -f docker-compose.prod.yml exec -T db psql -U authentik authentik_db

# Restauration des fichiers de l'application
tar -xzf $BACKUP_DIR/app_backup_${BACKUP_DATE}.tar.gz -C $APP_DIR

# Restauration des fichiers média (si disponibles)
if [ -f "$BACKUP_DIR/media_backup_${BACKUP_DATE}.tar.gz" ]; then
    tar -xzf $BACKUP_DIR/media_backup_${BACKUP_DATE}.tar.gz -C $APP_DIR
fi

# Redémarrage des services
docker compose -f docker-compose.prod.yml up -d

echo "Restauration terminée"
```

### 3. Mise à jour de l'application

Créez `/opt/authentik/scripts/update.sh` :

```bash
#!/bin/bash

# Configuration
APP_DIR="/opt/authentik"
BACKUP_DIR="/opt/authentik/backups"

echo "Mise à jour d'Authentik IAM..."

# Sauvegarde avant mise à jour
echo "Sauvegarde en cours..."
/opt/authentik/scripts/full_backup.sh

# Arrêt des services
echo "Arrêt des services..."
docker compose -f docker-compose.prod.yml down

# Sauvegarde Git
echo "Sauvegarde Git..."
git add .
git commit -m "Backup before update $(date)"

# Mise à jour du code
echo "Mise à jour du code..."
git pull origin main

# Reconstruction des images
echo "Reconstruction des images..."
docker compose -f docker-compose.prod.yml build

# Application des migrations
echo "Application des migrations..."
docker compose -f docker-compose.prod.yml run --rm web python manage.py migrate

# Collecte des fichiers statiques
echo "Collecte des fichiers statiques..."
docker compose -f docker-compose.prod.yml run --rm web python manage.py collectstatic --noinput

# Redémarrage des services
echo "Redémarrage des services..."
docker compose -f docker-compose.prod.yml up -d

# Vérification du statut
echo "Vérification du statut..."
docker compose -f docker-compose.prod.yml ps

echo "Mise à jour terminée"
```

## Dépannage

### 1. Vérification des services

```bash
# Statut des services Docker
docker compose -f docker-compose.prod.yml ps

# Logs des services
docker compose -f docker-compose.prod.yml logs web
docker compose -f docker-compose.prod.yml logs db
docker compose -f docker-compose.prod.yml logs redis

# Statut des services système
sudo systemctl status nginx
sudo systemctl status docker
```

### 2. Problèmes courants

#### Erreur de connexion à la base de données

```bash
# Vérification de la base de données
docker compose -f docker-compose.prod.yml exec db psql -U authentik -d authentik_db -c "SELECT version();"

# Redémarrage de la base de données
docker compose -f docker-compose.prod.yml restart db
```

#### Erreur de permissions

```bash
# Vérification des permissions
ls -la /opt/authentik/

# Correction des permissions
sudo chown -R $USER:$USER /opt/authentik/
sudo chmod -R 755 /opt/authentik/
```

#### Problème de SSL

```bash
# Vérification du certificat SSL
sudo certbot certificates

# Renouvellement manuel
sudo certbot renew

# Test de la configuration Nginx
sudo nginx -t
```

### 3. Logs et débogage

```bash
# Logs de l'application
tail -f /opt/authentik/logs/authentik.log

# Logs de Nginx
sudo tail -f /var/log/nginx/authentik_error.log

# Logs système
sudo journalctl -u nginx -f
sudo journalctl -u docker -f
```

### 4. Test de l'application

```bash
# Test de l'API
curl -I https://votre-domaine.com/api/

# Test de l'interface web
curl -I https://votre-domaine.com/

# Test de la base de données
docker compose -f docker-compose.prod.yml exec web python manage.py check --database default
```

---

## Conclusion

Votre déploiement d'Authentik IAM sur Hetzner Ubuntu est maintenant opérationnel ! 

### Points clés à retenir :

1. **Sécurité** : Firewall configuré, SSL activé, fail2ban installé
2. **Monitoring** : Logs configurés, scripts de monitoring en place
3. **Sauvegarde** : Sauvegardes automatiques quotidiennes
4. **Maintenance** : Scripts de mise à jour et de restauration

### Prochaines étapes :

1. Configurez votre domaine DNS
2. Testez toutes les fonctionnalités
3. Configurez les notifications de monitoring
4. Planifiez les sauvegardes hors site

Pour toute question ou problème, consultez les logs et la documentation, ou contactez l'équipe de développement.
