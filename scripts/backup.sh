#!/bin/bash

# Script de sauvegarde pour Authentik IAM
# Usage: ./backup.sh [backup_type]
# backup_type: db, full, media (défaut: db)

set -e

# Configuration
BACKUP_TYPE=${1:-db}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
BACKUP_DIR="$PROJECT_DIR/backups"
DATE=$(date +%Y%m%d_%H%M%S)
LOG_FILE="$PROJECT_DIR/logs/backup.log"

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
    
    # Vérification du fichier docker-compose
    if [ ! -f "$PROJECT_DIR/docker-compose.prod.yml" ]; then
        error "Fichier docker-compose.prod.yml non trouvé"
    fi
    
    # Création du répertoire de sauvegarde
    mkdir -p "$BACKUP_DIR"
    
    log "Prérequis vérifiés ✓"
}

# Sauvegarde de la base de données
backup_database() {
    log "Sauvegarde de la base de données..."
    
    cd "$PROJECT_DIR"
    
    # Vérification que la base de données est accessible
    if ! docker compose -f docker-compose.prod.yml exec db pg_isready -U authentik > /dev/null 2>&1; then
        error "Base de données non accessible"
    fi
    
    # Sauvegarde de la base de données
    docker compose -f docker-compose.prod.yml exec -T db pg_dump -U authentik authentik_db > "$BACKUP_DIR/db_backup_$DATE.sql"
    
    # Compression de la sauvegarde
    gzip "$BACKUP_DIR/db_backup_$DATE.sql"
    
    # Vérification de la sauvegarde
    if [ -f "$BACKUP_DIR/db_backup_$DATE.sql.gz" ]; then
        log "Sauvegarde de la base de données terminée: db_backup_$DATE.sql.gz"
    else
        error "Échec de la sauvegarde de la base de données"
    fi
}

# Sauvegarde des fichiers média
backup_media() {
    log "Sauvegarde des fichiers média..."
    
    cd "$PROJECT_DIR"
    
    # Vérification de l'existence du répertoire média
    if [ ! -d "media" ]; then
        warning "Répertoire média non trouvé"
        return
    fi
    
    # Sauvegarde des fichiers média
    tar -czf "$BACKUP_DIR/media_backup_$DATE.tar.gz" -C "$PROJECT_DIR" media/
    
    # Vérification de la sauvegarde
    if [ -f "$BACKUP_DIR/media_backup_$DATE.tar.gz" ]; then
        log "Sauvegarde des fichiers média terminée: media_backup_$DATE.tar.gz"
    else
        error "Échec de la sauvegarde des fichiers média"
    fi
}

# Sauvegarde complète
backup_full() {
    log "Sauvegarde complète..."
    
    cd "$PROJECT_DIR"
    
    # Sauvegarde de la base de données
    backup_database
    
    # Sauvegarde des fichiers média
    backup_media
    
    # Sauvegarde des fichiers de l'application (sans les répertoires volumineux)
    tar -czf "$BACKUP_DIR/app_backup_$DATE.tar.gz" \
        --exclude='backups' \
        --exclude='logs' \
        --exclude='staticfiles' \
        --exclude='media' \
        --exclude='.git' \
        --exclude='node_modules' \
        --exclude='__pycache__' \
        --exclude='*.pyc' \
        -C "$PROJECT_DIR" .
    
    # Vérification de la sauvegarde
    if [ -f "$BACKUP_DIR/app_backup_$DATE.tar.gz" ]; then
        log "Sauvegarde complète terminée: app_backup_$DATE.tar.gz"
    else
        error "Échec de la sauvegarde complète"
    fi
}

# Nettoyage des anciennes sauvegardes
cleanup_old_backups() {
    log "Nettoyage des anciennes sauvegardes..."
    
    # Suppression des sauvegardes de plus de 7 jours
    find "$BACKUP_DIR" -name "db_backup_*.sql.gz" -mtime +7 -delete
    find "$BACKUP_DIR" -name "media_backup_*.tar.gz" -mtime +7 -delete
    find "$BACKUP_DIR" -name "app_backup_*.tar.gz" -mtime +7 -delete
    
    log "Nettoyage terminé ✓"
}

# Affichage des statistiques
show_statistics() {
    log "Statistiques des sauvegardes:"
    
    # Nombre de sauvegardes
    DB_COUNT=$(ls -1 "$BACKUP_DIR"/db_backup_*.sql.gz 2>/dev/null | wc -l)
    MEDIA_COUNT=$(ls -1 "$BACKUP_DIR"/media_backup_*.tar.gz 2>/dev/null | wc -l)
    APP_COUNT=$(ls -1 "$BACKUP_DIR"/app_backup_*.tar.gz 2>/dev/null | wc -l)
    
    echo "  - Sauvegardes de base de données: $DB_COUNT"
    echo "  - Sauvegardes de fichiers média: $MEDIA_COUNT"
    echo "  - Sauvegardes complètes: $APP_COUNT"
    
    # Taille totale des sauvegardes
    TOTAL_SIZE=$(du -sh "$BACKUP_DIR" 2>/dev/null | cut -f1)
    echo "  - Taille totale: $TOTAL_SIZE"
}

# Fonction principale
main() {
    log "Début de la sauvegarde (type: $BACKUP_TYPE)"
    
    check_prerequisites
    
    case $BACKUP_TYPE in
        "db")
            backup_database
            ;;
        "media")
            backup_media
            ;;
        "full")
            backup_full
            ;;
        *)
            error "Type de sauvegarde invalide: $BACKUP_TYPE (db, media, full)"
            ;;
    esac
    
    cleanup_old_backups
    show_statistics
    
    log "Sauvegarde terminée avec succès !"
}

# Gestion des erreurs
trap 'error "Sauvegarde interrompue"' INT TERM

# Exécution du script principal
main "$@"
