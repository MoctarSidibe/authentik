#!/bin/bash

# Script de monitoring pour Authentik IAM
# Usage: ./monitor.sh

set -e

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
LOG_FILE="$PROJECT_DIR/logs/monitor.log"
ALERT_EMAIL="admin@example.com"  # Configurez votre email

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
}

warning() {
    echo -e "${YELLOW}[$(date '+%Y-%m-%d %H:%M:%S')] WARNING:${NC} $1" | tee -a "$LOG_FILE"
}

# Vérification de l'espace disque
check_disk_space() {
    local usage=$(df -h / | awk 'NR==2 {print $5}' | sed 's/%//')
    
    if [ $usage -gt 90 ]; then
        error "ALERTE: Utilisation disque critique: ${usage}%"
        send_alert "Utilisation disque critique: ${usage}%"
    elif [ $usage -gt 80 ]; then
        warning "Utilisation disque élevée: ${usage}%"
    else
        log "Utilisation disque: ${usage}%"
    fi
}

# Vérification de la mémoire
check_memory() {
    local usage=$(free | awk 'NR==2{printf "%.0f", $3*100/$2}')
    
    if [ $usage -gt 90 ]; then
        error "ALERTE: Utilisation mémoire critique: ${usage}%"
        send_alert "Utilisation mémoire critique: ${usage}%"
    elif [ $usage -gt 80 ]; then
        warning "Utilisation mémoire élevée: ${usage}%"
    else
        log "Utilisation mémoire: ${usage}%"
    fi
}

# Vérification des services Docker
check_docker_services() {
    cd "$PROJECT_DIR"
    
    if ! docker compose -f docker-compose.prod.yml ps | grep -q "Up"; then
        error "ALERTE: Services Docker non démarrés"
        send_alert "Services Docker non démarrés"
        
        # Tentative de redémarrage
        log "Tentative de redémarrage des services..."
        docker compose -f docker-compose.prod.yml up -d
    else
        log "Services Docker: OK"
    fi
}

# Vérification de Nginx
check_nginx() {
    if ! systemctl is-active --quiet nginx; then
        error "ALERTE: Nginx non actif"
        send_alert "Nginx non actif"
        
        # Tentative de redémarrage
        log "Tentative de redémarrage de Nginx..."
        sudo systemctl restart nginx
    else
        log "Nginx: OK"
    fi
}

# Vérification de l'application
check_application() {
    local response=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8000/api/ || echo "000")
    
    if [ "$response" = "200" ]; then
        log "Application: OK"
    else
        error "ALERTE: Application non accessible (HTTP $response)"
        send_alert "Application non accessible (HTTP $response)"
    fi
}

# Vérification de la base de données
check_database() {
    cd "$PROJECT_DIR"
    
    if docker compose -f docker-compose.prod.yml exec db pg_isready -U authentik > /dev/null 2>&1; then
        log "Base de données: OK"
    else
        error "ALERTE: Base de données non accessible"
        send_alert "Base de données non accessible"
    fi
}

# Vérification de Redis
check_redis() {
    cd "$PROJECT_DIR"
    
    if docker compose -f docker-compose.prod.yml exec redis redis-cli ping > /dev/null 2>&1; then
        log "Redis: OK"
    else
        error "ALERTE: Redis non accessible"
        send_alert "Redis non accessible"
    fi
}

# Vérification des logs d'erreur
check_error_logs() {
    local error_count=$(grep -c "ERROR" "$PROJECT_DIR/logs/authentik.log" 2>/dev/null || echo "0")
    
    if [ $error_count -gt 10 ]; then
        warning "Nombre élevé d'erreurs dans les logs: $error_count"
    else
        log "Logs d'erreur: $error_count erreurs"
    fi
}

# Envoi d'alerte par email
send_alert() {
    local message="$1"
    
    if command -v mail &> /dev/null && [ -n "$ALERT_EMAIL" ]; then
        echo "Alerte Authentik IAM: $message" | mail -s "Alerte Authentik IAM" "$ALERT_EMAIL"
    fi
}

# Génération du rapport
generate_report() {
    local report_file="$PROJECT_DIR/logs/monitor_report_$(date +%Y%m%d).txt"
    
    {
        echo "=== Rapport de monitoring Authentik IAM ==="
        echo "Date: $(date)"
        echo ""
        echo "=== Ressources système ==="
        echo "Utilisation disque: $(df -h / | awk 'NR==2 {print $5}')"
        echo "Utilisation mémoire: $(free | awk 'NR==2{printf "%.0f%%", $3*100/$2}')"
        echo "Charge système: $(uptime | awk -F'load average:' '{print $2}')"
        echo ""
        echo "=== Services ==="
        echo "Docker: $(systemctl is-active docker)"
        echo "Nginx: $(systemctl is-active nginx)"
        echo "Fail2ban: $(systemctl is-active fail2ban)"
        echo ""
        echo "=== Application ==="
        echo "Statut API: $(curl -s -o /dev/null -w "%{http_code}" http://localhost:8000/api/ || echo "Erreur")"
        echo "Statut Web: $(curl -s -o /dev/null -w "%{http_code}" http://localhost:8000/ || echo "Erreur")"
        echo ""
        echo "=== Base de données ==="
        cd "$PROJECT_DIR"
        if docker compose -f docker-compose.prod.yml exec db pg_isready -U authentik > /dev/null 2>&1; then
            echo "PostgreSQL: OK"
        else
            echo "PostgreSQL: ERREUR"
        fi
        echo ""
        echo "=== Redis ==="
        if docker compose -f docker-compose.prod.yml exec redis redis-cli ping > /dev/null 2>&1; then
            echo "Redis: OK"
        else
            echo "Redis: ERREUR"
        fi
    } > "$report_file"
    
    log "Rapport généré: $report_file"
}

# Fonction principale
main() {
    log "Début du monitoring..."
    
    check_disk_space
    check_memory
    check_docker_services
    check_nginx
    check_application
    check_database
    check_redis
    check_error_logs
    
    generate_report
    
    log "Monitoring terminé"
}

# Exécution du script principal
main "$@"
