#!/bin/bash

# Script de déploiement automatique pour Authentik IAM
# Usage: ./deploy.sh [environment]
# Environment: dev, staging, prod (défaut: prod)

set -e

# Configuration
ENVIRONMENT=${1:-prod}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
LOG_FILE="$PROJECT_DIR/logs/deploy.log"

# Couleurs pour les messages
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Fonction de logging
log() {
    echo -e "${GREEN}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} $1" | tee -a "$LOG_FILE"
}

error() {
    echo -e "${RED}[$(date '+%Y-%m-%d %H:%M:%S')] ERROR:${NC} $1" | tee -a "$LOG_FILE"
    exit 1
}

warning() {
    echo -e "${YELLOW}[$(date '+%Y-%m-%d %H:%M:%S')] WARNING:${NC} $1" | tee -a "$LOG_FILE"
}

# Vérification des prérequis
check_prerequisites() {
    log "Vérification des prérequis..."
    
    # Vérification de Docker
    if ! command -v docker &> /dev/null; then
        error "Docker n'est pas installé"
    fi
    
    # Vérification de Docker Compose
    if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
        error "Docker Compose n'est pas installé"
    fi
    
    # Vérification du fichier .env
    if [ ! -f "$PROJECT_DIR/.env" ]; then
        error "Fichier .env non trouvé. Copiez env.example vers .env et configurez-le"
    fi
    
    log "Prérequis vérifiés ✓"
}

# Installation des dépendances système
install_system_dependencies() {
    log "Installation des dépendances système..."
    
    # Mise à jour des paquets
    sudo apt update -y
    
    # Installation des dépendances
    sudo apt install -y curl wget git vim htop unzip ufw fail2ban nginx certbot python3-certbot-nginx
    
    log "Dépendances système installées ✓"
}

# Configuration du firewall
configure_firewall() {
    log "Configuration du firewall..."
    
    # Configuration UFW
    sudo ufw default deny incoming
    sudo ufw default allow outgoing
    sudo ufw allow ssh
    sudo ufw allow 80
    sudo ufw allow 443
    
    # Activation du firewall
    sudo ufw --force enable
    
    log "Firewall configuré ✓"
}

# Configuration de l'environnement
configure_environment() {
    log "Configuration de l'environnement..."
    
    cd "$PROJECT_DIR"
    
    # Création des répertoires nécessaires
    mkdir -p logs backups staticfiles media
    
    # Configuration des permissions
    chmod 755 logs backups staticfiles media
    
    log "Environnement configuré ✓"
}

# Construction et démarrage des services
deploy_services() {
    log "Déploiement des services..."
    
    cd "$PROJECT_DIR"
    
    # Construction des images
    log "Construction des images Docker..."
    docker compose -f docker-compose.prod.yml build
    
    # Démarrage des services
    log "Démarrage des services..."
    docker compose -f docker-compose.prod.yml up -d
    
    # Attente du démarrage des services
    log "Attente du démarrage des services..."
    sleep 30
    
    # Vérification du statut
    if ! docker compose -f docker-compose.prod.yml ps | grep -q "Up"; then
        error "Échec du démarrage des services"
    fi
    
    log "Services déployés ✓"
}

# Configuration de la base de données
setup_database() {
    log "Configuration de la base de données..."
    
    cd "$PROJECT_DIR"
    
    # Attente de la base de données
    log "Attente de la base de données..."
    sleep 10
    
    # Application des migrations
    log "Application des migrations..."
    docker compose -f docker-compose.prod.yml exec web python manage.py migrate
    
    # Collecte des fichiers statiques
    log "Collecte des fichiers statiques..."
    docker compose -f docker-compose.prod.yml exec web python manage.py collectstatic --noinput
    
    log "Base de données configurée ✓"
}

# Création du superutilisateur
create_superuser() {
    log "Création du superutilisateur..."
    
    cd "$PROJECT_DIR"
    
    # Vérification si un superutilisateur existe déjà
    if docker compose -f docker-compose.prod.yml exec web python manage.py shell -c "from django.contrib.auth import get_user_model; User = get_user_model(); print('Superuser exists' if User.objects.filter(is_superuser=True).exists() else 'No superuser')" | grep -q "Superuser exists"; then
        warning "Un superutilisateur existe déjà"
        return
    fi
    
    # Création du superutilisateur
    docker compose -f docker-compose.prod.yml exec web python manage.py createsuperuser
    
    log "Superutilisateur créé ✓"
}

# Configuration de Nginx
configure_nginx() {
    log "Configuration de Nginx..."
    
    # Création de la configuration Nginx
    sudo tee /etc/nginx/sites-available/authentik > /dev/null <<EOF
server {
    listen 80;
    server_name _;
    
    location / {
        proxy_pass http://127.0.0.1:8000;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
    
    location /static/ {
        alias $PROJECT_DIR/staticfiles/;
        expires 1y;
        add_header Cache-Control "public, immutable";
    }
    
    location /media/ {
        alias $PROJECT_DIR/media/;
        expires 1y;
        add_header Cache-Control "public";
    }
}
EOF
    
    # Activation du site
    sudo ln -sf /etc/nginx/sites-available/authentik /etc/nginx/sites-enabled/
    sudo rm -f /etc/nginx/sites-enabled/default
    
    # Test de la configuration
    sudo nginx -t
    
    # Redémarrage de Nginx
    sudo systemctl restart nginx
    
    log "Nginx configuré ✓"
}

# Configuration de la surveillance
setup_monitoring() {
    log "Configuration de la surveillance..."
    
    # Configuration de fail2ban
    sudo tee /etc/fail2ban/jail.local > /dev/null <<EOF
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 3

[sshd]
enabled = true
port = ssh
logpath = /var/log/auth.log
maxretry = 3
EOF
    
    # Démarrage de fail2ban
    sudo systemctl enable fail2ban
    sudo systemctl start fail2ban
    
    # Configuration de la rotation des logs
    sudo tee /etc/logrotate.d/authentik > /dev/null <<EOF
$PROJECT_DIR/logs/*.log {
    daily
    missingok
    rotate 30
    compress
    delaycompress
    notifempty
    create 644 $USER $USER
}
EOF
    
    log "Surveillance configurée ✓"
}

# Configuration des tâches cron
setup_cron() {
    log "Configuration des tâches cron..."
    
    # Ajout des tâches cron
    (crontab -l 2>/dev/null; echo "0 2 * * * $PROJECT_DIR/scripts/backup.sh >> $PROJECT_DIR/logs/backup.log 2>&1") | crontab -
    (crontab -l 2>/dev/null; echo "*/5 * * * * $PROJECT_DIR/scripts/monitor.sh >> $PROJECT_DIR/logs/monitor.log 2>&1") | crontab -
    
    log "Tâches cron configurées ✓"
}

# Test de l'application
test_application() {
    log "Test de l'application..."
    
    # Test de l'API
    if curl -f http://localhost:8000/api/ > /dev/null 2>&1; then
        log "API accessible ✓"
    else
        warning "API non accessible"
    fi
    
    # Test de l'interface web
    if curl -f http://localhost:8000/ > /dev/null 2>&1; then
        log "Interface web accessible ✓"
    else
        warning "Interface web non accessible"
    fi
    
    log "Tests terminés ✓"
}

# Fonction principale
main() {
    log "Début du déploiement d'Authentik IAM (environnement: $ENVIRONMENT)"
    
    check_prerequisites
    install_system_dependencies
    configure_firewall
    configure_environment
    deploy_services
    setup_database
    create_superuser
    configure_nginx
    setup_monitoring
    setup_cron
    test_application
    
    log "Déploiement terminé avec succès !"
    log "Application accessible sur: http://$(curl -s ifconfig.me):8000"
    log "API documentation: http://$(curl -s ifconfig.me):8000/api/docs/"
    log "Administration: http://$(curl -s ifconfig.me):8000/admin/"
}

# Gestion des erreurs
trap 'error "Déploiement interrompu"' INT TERM

# Exécution du script principal
main "$@"
