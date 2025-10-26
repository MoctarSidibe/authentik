# Authentik IAM Module

Un module IAM (Identity and Access Management) basé sur Authentik pour la gestion des identités et des accès.

## 🚀 Fonctionnalités

- **Gestion des utilisateurs** : Création, modification, suppression d'utilisateurs
- **Gestion des groupes** : Organisation des utilisateurs en groupes
- **Gestion des rôles** : Attribution de permissions et rôles
- **Authentification** : Login/logout sécurisé
- **API REST** : Endpoints pour intégration frontend
- **Interface française** : UI entièrement en français

## 📋 Prérequis

- Python 3.8+
- Docker & Docker Compose
- PostgreSQL
- Redis

## 🛠️ Installation

### Développement local

```bash
# Cloner le repository
git clone https://github.com/MoctarSidibe/authentik.git
cd authentik

# Installer les dépendances
pip install -r requirements.txt

# Configurer l'environnement
cp .env.example .env
# Éditer .env avec vos configurations

# Démarrer les services
docker-compose up -d

# Appliquer les migrations
python manage.py migrate

# Créer un superutilisateur
python manage.py createsuperuser

# Démarrer le serveur de développement
python manage.py runserver
```

### Déploiement sur Hetzner Ubuntu

Voir [DEPLOYMENT.md](docs/DEPLOYMENT.md) pour les instructions complètes.

## 📚 Documentation

- [Guide d'utilisation](docs/USAGE.md) - Comment utiliser le module Authentik
- [API Documentation](docs/API.md) - Endpoints pour les développeurs frontend
- [Guide de déploiement](docs/DEPLOYMENT.md) - Déploiement sur Hetzner Ubuntu

## 🔗 API Endpoints

### Authentification
- `POST /api/auth/login` - Connexion utilisateur
- `POST /api/auth/logout` - Déconnexion
- `GET /api/auth/me` - Informations utilisateur actuel

### Utilisateurs
- `GET /api/users/` - Liste des utilisateurs
- `POST /api/users/` - Créer un utilisateur
- `GET /api/users/{id}/` - Détails d'un utilisateur
- `PUT /api/users/{id}/` - Modifier un utilisateur
- `DELETE /api/users/{id}/` - Supprimer un utilisateur

### Groupes
- `GET /api/groups/` - Liste des groupes
- `POST /api/groups/` - Créer un groupe
- `GET /api/groups/{id}/` - Détails d'un groupe
- `PUT /api/groups/{id}/` - Modifier un groupe
- `DELETE /api/groups/{id}/` - Supprimer un groupe

## 🏗️ Architecture

```
authentik/
├── app/                    # Application Django principale
│   ├── models/            # Modèles de données
│   ├── views/             # Vues API
│   ├── serializers/       # Sérialiseurs Django REST
│   ├── permissions/       # Gestion des permissions
│   └── utils/             # Utilitaires
├── frontend/              # Interface utilisateur française
├── docs/                  # Documentation
├── docker/                # Configuration Docker
└── scripts/               # Scripts de déploiement
```

## 🤝 Contribution

1. Fork le projet
2. Créer une branche feature (`git checkout -b feature/nouvelle-fonctionnalite`)
3. Commit vos changements (`git commit -am 'Ajouter nouvelle fonctionnalité'`)
4. Push vers la branche (`git push origin feature/nouvelle-fonctionnalite`)
5. Créer une Pull Request

## 📄 Licence

Ce projet est sous licence MIT. Voir le fichier [LICENSE](LICENSE) pour plus de détails.

## 📞 Support

Pour toute question ou problème, ouvrez une issue sur GitHub ou contactez l'équipe de développement.
