#!/bin/bash

# Script de mise à jour pour Authentik IAM
# Usage: ./update.sh

set -e

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
LOG_FILE="$PROJECT_DIR/logs/update.log"
BACKUP_DIR="$PROJECT_DIR/backups"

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
    
    # Vérification de Git
    if ! command -v git &> /dev/null; then
        error "Git n'est pas installé"
    fi
    
    # Vérification de Docker
    if ! command -v docker &> /dev/null; then
        error "Docker n'est pas installé"
    fi
    
    # Vérification du fichier docker-compose
    if [ ! -f "$PROJECT_DIR/docker-compose.prod.yml" ]; then
        error "Fichier docker-compose.prod.yml non trouvé"
    fi
    
    log "Prérequis vérifiés ✓"
}

# Sauvegarde avant mise à jour
backup_before_update() {
    log "Sauvegarde avant mise à jour..."
    
    # Exécution du script de sauvegarde
    if [ -f "$SCRIPT_DIR/backup.sh" ]; then
        "$SCRIPT_DIR/backup.sh" full
    else
        warning "Script de sauvegarde non trouvé"
    fi
    
    log "Sauvegarde terminée ✓"
}

# Sauvegarde Git
git_backup() {
    log "Sauvegarde Git..."
    
    cd "$PROJECT_DIR"
    
    # Ajout de tous les fichiers modifiés
    git add .
    
    # Commit de sauvegarde
    git commit -m "Backup before update $(date)" || warning "Aucun changement à commiter"
    
    log "Sauvegarde Git terminée ✓"
}

# Mise à jour du code
update_code() {
    log "Mise à jour du code..."
    
    cd "$PROJECT_DIR"
    
    # Sauvegarde de la branche actuelle
    local current_branch=$(git branch --show-current)
    
    # Récupération des dernières modifications
    git fetch origin
    
    # Vérification des modifications distantes
    local behind=$(git rev-list --count HEAD..origin/$current_branch)
    
    if [ $behind -eq 0 ]; then
        log "Aucune mise à jour disponible"
        return
    fi
    
    log "Mise à jour disponible: $behind commit(s)"
    
    # Mise à jour du code
    git pull origin $current_branch
    
    log "Code mis à jour ✓"
}

# Mise à jour des dépendances
update_dependencies() {
    log "Mise à jour des dépendances..."
    
    cd "$PROJECT_DIR"
    
    # Vérification du fichier requirements.txt
    if [ -f "requirements.txt" ]; then
        log "Requirements.txt trouvé"
    else
        warning "Fichier requirements.txt non trouvé"
    fi
    
    log "Dépendances vérifiées ✓"
}

# Reconstruction des images Docker
rebuild_images() {
    log "Reconstruction des images Docker..."
    
    cd "$PROJECT_DIR"
    
    # Arrêt des services
    log "Arrêt des services..."
    docker compose -f docker-compose.prod.yml down
    
    # Reconstruction des images
    log "Reconstruction des images..."
    docker compose -f docker-compose.prod.yml build --no-cache
    
    log "Images reconstruites ✓"
}

# Application des migrations
apply_migrations() {
    log "Application des migrations..."
    
    cd "$PROJECT_DIR"
    
    # Démarrage des services nécessaires
    docker compose -f docker-compose.prod.yml up -d db redis
    
    # Attente du démarrage de la base de données
    log "Attente du démarrage de la base de données..."
    sleep 10
    
    # Application des migrations
    docker compose -f docker-compose.prod.yml run --rm web python manage.py migrate
    
    log "Migrations appliquées ✓"
}

# Collecte des fichiers statiques
collect_static() {
    log "Collecte des fichiers statiques..."
    
    cd "$PROJECT_DIR"
    
    # Collecte des fichiers statiques
    docker compose -f docker-compose.prod.yml run --rm web python manage.py collectstatic --noinput
    
    log "Fichiers statiques collectés ✓"
}

# Redémarrage des services
restart_services() {
    log "Redémarrage des services..."
    
    cd "$PROJECT_DIR"
    
    # Démarrage de tous les services
    docker compose -f docker-compose.prod.yml up -d
    
    # Attente du démarrage
    log "Attente du démarrage des services..."
    sleep 30
    
    # Vérification du statut
    if ! docker compose -f docker-compose.prod.yml ps | grep -q "Up"; then
        error "Échec du démarrage des services"
    fi
    
    log "Services redémarrés ✓"
}

# Test de l'application
test_application() {
    log "Test de l'application..."
    
    # Test de l'API
    local api_status=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8000/api/ || echo "000")
    
    if [ "$api_status" = "200" ]; then
        log "API: OK"
    else
        error "API non accessible (HTTP $api_status)"
    fi
    
    # Test de l'interface web
    local web_status=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8000/ || echo "000")
    
    if [ "$web_status" = "200" ]; then
        log "Interface web: OK"
    else
        error "Interface web non accessible (HTTP $web_status)"
    fi
    
    log "Tests terminés ✓"
}

# Nettoyage
cleanup() {
    log "Nettoyage..."
    
    # Suppression des images Docker inutilisées
    docker image prune -f
    
    # Suppression des conteneurs arrêtés
    docker container prune -f
    
    # Suppression des volumes inutilisés
    docker volume prune -f
    
    log "Nettoyage terminé ✓"
}

# Fonction principale
main() {
    log "Début de la mise à jour d'Authentik IAM"
    
    check_prerequisites
    backup_before_update
    git_backup
    update_code
    update_dependencies
    rebuild_images
    apply_migrations
    collect_static
    restart_services
    test_application
    cleanup
    
    log "Mise à jour terminée avec succès !"
    log "Application accessible sur: http://$(curl -s ifconfig.me):8000"
}

# Gestion des erreurs
trap 'error "Mise à jour interrompue"' INT TERM

# Exécution du script principal
main "$@"
