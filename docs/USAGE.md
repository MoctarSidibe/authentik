# Authentik IAM - Guide d'utilisation

## 📋 Table des matières

1. [Introduction](#introduction)
2. [Installation et configuration](#installation-et-configuration)
3. [Interface utilisateur](#interface-utilisateur)
4. [Gestion des utilisateurs](#gestion-des-utilisateurs)
5. [Gestion des groupes](#gestion-des-groupes)
6. [Gestion des permissions](#gestion-des-permissions)
7. [API REST](#api-rest)
8. [Journaux d'audit](#journaux-daudit)
9. [Sécurité](#sécurité)
10. [Dépannage](#dépannage)

## Introduction

Authentik IAM est un système complet de gestion des identités et des accès (IAM) développé avec Django. Il offre une interface française intuitive et une API REST puissante pour intégrer la gestion des identités dans vos applications.

### Fonctionnalités principales

- **Gestion des utilisateurs** : Création, modification, suppression et authentification
- **Gestion des groupes** : Organisation des utilisateurs en groupes
- **Gestion des permissions** : Contrôle d'accès granulaire
- **Interface française** : UI entièrement en français
- **API REST** : Endpoints pour intégration frontend
- **Journaux d'audit** : Traçabilité complète des actions
- **Sécurité avancée** : Protection contre les attaques courantes

## Installation et configuration

### Prérequis

- Python 3.8+
- PostgreSQL 12+
- Redis 6+
- Docker & Docker Compose (optionnel)

### Installation rapide avec Docker

```bash
# Cloner le repository
git clone https://github.com/MoctarSidibe/authentik.git
cd authentik

# Configurer l'environnement
cp env.example .env
# Éditer .env avec vos configurations

# Démarrer les services
docker-compose up -d

# Appliquer les migrations
docker-compose exec web python manage.py migrate

# Créer un superutilisateur
docker-compose exec web python manage.py createsuperuser

# Accéder à l'application
# Interface web : http://localhost:8000
# API docs : http://localhost:8000/api/docs/
# Admin : http://localhost:8000/admin/
```

### Installation manuelle

```bash
# Installer les dépendances
pip install -r requirements.txt

# Configurer la base de données
python manage.py migrate

# Créer un superutilisateur
python manage.py createsuperuser

# Collecter les fichiers statiques
python manage.py collectstatic

# Démarrer le serveur
python manage.py runserver
```

## Interface utilisateur

### Connexion

1. Accédez à `http://localhost:8000`
2. Cliquez sur "Se connecter"
3. Entrez votre email et mot de passe
4. Vous êtes redirigé vers le tableau de bord

### Tableau de bord

Le tableau de bord affiche :
- **Statistiques** : Nombre d'utilisateurs, groupes, permissions
- **Activité récente** : Dernières actions effectuées
- **Profil utilisateur** : Informations et actions rapides
- **Actions rapides** : Boutons pour créer rapidement des éléments

### Navigation

La barre latérale permet d'accéder à :
- **Tableau de bord** : Vue d'ensemble
- **Utilisateurs** : Gestion des comptes utilisateurs
- **Groupes** : Organisation des utilisateurs
- **Permissions** : Contrôle d'accès
- **Journaux d'audit** : Historique des actions
- **Documentation API** : Guide des endpoints
- **Administration** : Interface Django admin

## Gestion des utilisateurs

### Créer un utilisateur

1. Naviguez vers "Utilisateurs"
2. Cliquez sur "Nouvel utilisateur"
3. Remplissez le formulaire :
   - **Nom d'utilisateur** : Identifiant unique
   - **Email** : Adresse email (obligatoire)
   - **Prénom** : Prénom de l'utilisateur
   - **Nom** : Nom de famille
   - **Téléphone** : Numéro de téléphone (optionnel)
   - **Mot de passe** : Mot de passe sécurisé
   - **Confirmation** : Répétez le mot de passe
4. Cliquez sur "Créer"

### Modifier un utilisateur

1. Dans la liste des utilisateurs, cliquez sur l'utilisateur à modifier
2. Modifiez les informations souhaitées
3. Cliquez sur "Sauvegarder"

### Gérer les permissions utilisateur

1. Ouvrez le profil utilisateur
2. Dans l'onglet "Permissions" :
   - **Groupes** : Ajoutez l'utilisateur à des groupes
   - **Permissions individuelles** : Attribuez des permissions spécifiques
3. Sauvegardez les modifications

### Désactiver un utilisateur

1. Ouvrez le profil utilisateur
2. Décochez "Compte actif"
3. Sauvegardez

## Gestion des groupes

### Créer un groupe

1. Naviguez vers "Groupes"
2. Cliquez sur "Nouveau groupe"
3. Remplissez le formulaire :
   - **Nom** : Nom du groupe
   - **Description** : Description du groupe
4. Cliquez sur "Créer"

### Ajouter des utilisateurs à un groupe

1. Ouvrez le groupe
2. Dans l'onglet "Utilisateurs" :
   - Sélectionnez les utilisateurs à ajouter
   - Cliquez sur "Ajouter au groupe"

### Attribuer des permissions à un groupe

1. Ouvrez le groupe
2. Dans l'onglet "Permissions" :
   - Sélectionnez les permissions à attribuer
   - Cliquez sur "Attribuer les permissions"

## Gestion des permissions

### Créer une permission

1. Naviguez vers "Permissions"
2. Cliquez sur "Nouvelle permission"
3. Remplissez le formulaire :
   - **Nom** : Nom descriptif de la permission
   - **Code** : Code unique pour la permission
   - **Description** : Description détaillée
4. Cliquez sur "Créer"

### Types de permissions courantes

- **Lecture** : `read_*` - Accès en lecture seule
- **Écriture** : `write_*` - Accès en lecture/écriture
- **Administration** : `admin_*` - Accès administrateur
- **Suppression** : `delete_*` - Droit de suppression

### Exemples de permissions

```
read_users          # Lire la liste des utilisateurs
write_users         # Modifier les utilisateurs
delete_users        # Supprimer des utilisateurs
admin_system        # Accès administrateur système
read_reports        # Lire les rapports
write_reports       # Créer/modifier les rapports
```

## API REST

### Authentification

L'API utilise l'authentification par token. Pour obtenir un token :

```bash
curl -X POST http://localhost:8000/api/auth/login/ \
  -H "Content-Type: application/json" \
  -d '{
    "email": "votre@email.com",
    "password": "votre_mot_de_passe"
  }'
```

Réponse :
```json
{
  "message": "Connexion réussie",
  "token": "votre_token_ici",
  "user": {
    "id": 1,
    "email": "votre@email.com",
    "username": "utilisateur",
    "first_name": "Prénom",
    "last_name": "Nom"
  }
}
```

### Utiliser le token

Incluez le token dans l'en-tête `Authorization` :

```bash
curl -H "Authorization: Token votre_token_ici" \
  http://localhost:8000/api/users/
```

### Endpoints principaux

#### Authentification
- `POST /api/auth/login/` - Connexion
- `POST /api/auth/logout/` - Déconnexion
- `GET /api/auth/me/` - Informations utilisateur actuel
- `POST /api/auth/change-password/` - Changer le mot de passe

#### Utilisateurs
- `GET /api/users/` - Liste des utilisateurs
- `POST /api/users/` - Créer un utilisateur
- `GET /api/users/{id}/` - Détails d'un utilisateur
- `PUT /api/users/{id}/` - Modifier un utilisateur
- `DELETE /api/users/{id}/` - Supprimer un utilisateur

#### Groupes
- `GET /api/groups/` - Liste des groupes
- `POST /api/groups/` - Créer un groupe
- `GET /api/groups/{id}/` - Détails d'un groupe
- `PUT /api/groups/{id}/` - Modifier un groupe
- `DELETE /api/groups/{id}/` - Supprimer un groupe

#### Permissions
- `GET /api/permissions/` - Liste des permissions
- `POST /api/permissions/` - Créer une permission
- `GET /api/permissions/{id}/` - Détails d'une permission
- `PUT /api/permissions/{id}/` - Modifier une permission
- `DELETE /api/permissions/{id}/` - Supprimer une permission

#### Journaux d'audit
- `GET /api/permissions/audit-logs/` - Liste des journaux d'audit

### Filtrage et recherche

Tous les endpoints de liste supportent :

- **Filtrage** : `?is_active=true&is_verified=false`
- **Recherche** : `?search=nom_utilisateur`
- **Tri** : `?ordering=-created_at`
- **Pagination** : `?page=2&page_size=10`

Exemple :
```bash
curl "http://localhost:8000/api/users/?is_active=true&search=admin&ordering=-created_at"
```

### Exemples d'utilisation

#### Créer un utilisateur via API

```bash
curl -X POST http://localhost:8000/api/users/ \
  -H "Authorization: Token votre_token_ici" \
  -H "Content-Type: application/json" \
  -d '{
    "username": "nouvel_utilisateur",
    "email": "nouveau@email.com",
    "first_name": "Prénom",
    "last_name": "Nom",
    "password": "mot_de_passe_securise",
    "password_confirm": "mot_de_passe_securise"
  }'
```

#### Modifier un utilisateur

```bash
curl -X PUT http://localhost:8000/api/users/1/ \
  -H "Authorization: Token votre_token_ici" \
  -H "Content-Type: application/json" \
  -d '{
    "first_name": "Nouveau prénom",
    "is_active": true
  }'
```

## Journaux d'audit

### Consultation des journaux

1. Naviguez vers "Journaux d'audit"
2. Utilisez les filtres pour affiner la recherche :
   - **Action** : Type d'action (création, modification, etc.)
   - **Utilisateur** : Utilisateur ayant effectué l'action
   - **Ressource** : Ressource concernée
   - **Date** : Période d'activité

### Types d'actions tracées

- **Création** : Création d'utilisateurs, groupes, permissions
- **Lecture** : Consultation de données sensibles
- **Modification** : Modification d'informations
- **Suppression** : Suppression d'éléments
- **Connexion** : Connexions utilisateur
- **Déconnexion** : Déconnexions utilisateur

### Informations enregistrées

Pour chaque action :
- **Utilisateur** : Qui a effectué l'action
- **Action** : Type d'action
- **Ressource** : Élément concerné
- **Détails** : Informations supplémentaires (JSON)
- **Adresse IP** : Adresse IP de l'utilisateur
- **User Agent** : Navigateur utilisé
- **Horodatage** : Date et heure de l'action

## Sécurité

### Bonnes pratiques

1. **Mots de passe forts** :
   - Minimum 8 caractères
   - Mélange de lettres, chiffres et symboles
   - Pas de mots du dictionnaire

2. **Permissions minimales** :
   - Principe du moindre privilège
   - Attribuez seulement les permissions nécessaires

3. **Surveillance** :
   - Consultez régulièrement les journaux d'audit
   - Surveillez les connexions suspectes

4. **Mise à jour** :
   - Maintenez le système à jour
   - Appliquez les correctifs de sécurité

### Configuration de sécurité

Le système inclut plusieurs mesures de sécurité :

- **Protection CSRF** : Protection contre les attaques CSRF
- **Limitation de taux** : Protection contre les attaques par force brute
- **Validation des entrées** : Validation stricte des données
- **Chiffrement** : Mots de passe chiffrés
- **Sessions sécurisées** : Gestion sécurisée des sessions

### Audit de sécurité

Pour effectuer un audit de sécurité :

1. **Vérifiez les permissions** :
   ```bash
   # Lister toutes les permissions
   curl -H "Authorization: Token votre_token" \
     http://localhost:8000/api/permissions/
   ```

2. **Consultez les journaux** :
   ```bash
   # Journaux des dernières 24h
   curl -H "Authorization: Token votre_token" \
     "http://localhost:8000/api/permissions/audit-logs/?created_at__gte=$(date -d '1 day ago' -Iseconds)"
   ```

3. **Vérifiez les utilisateurs inactifs** :
   ```bash
   # Utilisateurs inactifs
   curl -H "Authorization: Token votre_token" \
     "http://localhost:8000/api/users/?is_active=false"
   ```

## Dépannage

### Problèmes courants

#### Erreur de connexion à la base de données

```bash
# Vérifiez la configuration
python manage.py check --database default

# Testez la connexion
python manage.py dbshell
```

#### Erreur de permissions

```bash
# Vérifiez les permissions des fichiers
ls -la static/
ls -la media/

# Corrigez les permissions
chmod -R 755 static/
chmod -R 755 media/
```

#### Problème de cache

```bash
# Videz le cache Redis
redis-cli FLUSHALL

# Redémarrez Celery
docker-compose restart celery
```

### Logs et débogage

#### Activer le mode debug

Dans `.env` :
```
DEBUG=True
LOG_LEVEL=DEBUG
```

#### Consulter les logs

```bash
# Logs de l'application
tail -f logs/authentik.log

# Logs Docker
docker-compose logs -f web
```

#### Test de l'API

```bash
# Test de santé
curl http://localhost:8000/api/auth/me/

# Test avec authentification
curl -H "Authorization: Token votre_token" \
  http://localhost:8000/api/users/
```

### Support

Pour obtenir de l'aide :

1. **Documentation API** : `http://localhost:8000/api/docs/`
2. **Interface admin** : `http://localhost:8000/admin/`
3. **Logs système** : Consultez les fichiers de logs
4. **GitHub Issues** : Signalez les problèmes sur GitHub

### Maintenance

#### Sauvegarde

```bash
# Sauvegarde de la base de données
pg_dump authentik_db > backup_$(date +%Y%m%d).sql

# Sauvegarde des fichiers média
tar -czf media_backup_$(date +%Y%m%d).tar.gz media/
```

#### Mise à jour

```bash
# Mise à jour du code
git pull origin main

# Mise à jour des dépendances
pip install -r requirements.txt

# Application des migrations
python manage.py migrate

# Redémarrage des services
docker-compose restart
```

---

## Conclusion

Authentik IAM offre une solution complète et sécurisée pour la gestion des identités et des accès. Avec son interface française intuitive et son API REST puissante, il s'intègre parfaitement dans vos applications existantes.

Pour toute question ou problème, consultez la documentation API ou contactez l'équipe de développement.
