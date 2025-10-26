# Authentik IAM - Documentation API

## 📋 Table des matières

1. [Introduction](#introduction)
2. [Authentification](#authentification)
3. [Endpoints d'authentification](#endpoints-dauthentification)
4. [Endpoints utilisateurs](#endpoints-utilisateurs)
5. [Endpoints groupes](#endpoints-groupes)
6. [Endpoints permissions](#endpoints-permissions)
7. [Journaux d'audit](#journaux-daudit)
8. [Codes d'erreur](#codes-derreur)
9. [Exemples d'intégration](#exemples-dintégration)
10. [SDK et bibliothèques](#sdk-et-bibliothèques)

## Introduction

L'API REST d'Authentik IAM permet aux développeurs frontend d'intégrer facilement la gestion des identités et des accès dans leurs applications. L'API est entièrement documentée avec OpenAPI/Swagger et accessible à l'adresse `/api/docs/`.

### Caractéristiques principales

- **RESTful** : Architecture REST standard
- **JSON** : Format de données JSON
- **Authentification par token** : Sécurisé avec des tokens d'accès
- **Documentation interactive** : Swagger UI intégré
- **Filtrage et recherche** : Requêtes flexibles
- **Pagination** : Gestion des grandes listes
- **Validation** : Validation stricte des données

### Base URL

```
http://localhost:8000/api/
```

### Format des réponses

Toutes les réponses sont au format JSON avec les codes de statut HTTP appropriés.

## Authentification

### Méthode d'authentification

L'API utilise l'authentification par token Django REST Framework. Chaque requête authentifiée doit inclure le token dans l'en-tête `Authorization`.

### Obtenir un token

```http
POST /api/auth/login/
Content-Type: application/json

{
  "email": "utilisateur@example.com",
  "password": "mot_de_passe"
}
```

**Réponse réussie (200)** :
```json
{
  "message": "Connexion réussie",
  "token": "9944b09199c62bcf9418ad846dd0e4bbdfc6ee4b",
  "user": {
    "id": 1,
    "username": "utilisateur",
    "email": "utilisateur@example.com",
    "first_name": "Prénom",
    "last_name": "Nom",
    "is_active": true,
    "is_verified": true,
    "created_at": "2024-01-01T10:00:00Z"
  }
}
```

**Réponse d'erreur (400)** :
```json
{
  "email": ["Ce champ est requis."],
  "password": ["Ce champ est requis."]
}
```

**Réponse d'erreur (401)** :
```json
{
  "non_field_errors": ["Identifiants invalides."]
}
```

### Utiliser le token

```http
GET /api/users/
Authorization: Token 9944b09199c62bcf9418ad846dd0e4bbdfc6ee4b
```

### Déconnexion

```http
POST /api/auth/logout/
Authorization: Token 9944b09199c62bcf9418ad846dd0e4bbdfc6ee4b
```

**Réponse (200)** :
```json
{
  "message": "Déconnexion réussie"
}
```

## Endpoints d'authentification

### POST /api/auth/login/

Authentifie un utilisateur et retourne un token d'accès.

**Paramètres** :
- `email` (string, requis) : Adresse email de l'utilisateur
- `password` (string, requis) : Mot de passe de l'utilisateur

**Réponse** :
- `200` : Connexion réussie
- `400` : Données invalides
- `401` : Identifiants invalides

### POST /api/auth/logout/

Déconnecte l'utilisateur actuel.

**Authentification** : Requise

**Réponse** :
- `200` : Déconnexion réussie

### GET /api/auth/me/

Retourne les informations de l'utilisateur connecté.

**Authentification** : Requise

**Réponse (200)** :
```json
{
  "id": 1,
  "username": "utilisateur",
  "email": "utilisateur@example.com",
  "first_name": "Prénom",
  "last_name": "Nom",
  "phone": "+33123456789",
  "avatar": "http://localhost:8000/media/avatars/avatar.jpg",
  "is_active": true,
  "is_verified": true,
  "is_staff": false,
  "created_at": "2024-01-01T10:00:00Z",
  "updated_at": "2024-01-01T10:00:00Z"
}
```

### POST /api/auth/change-password/

Permet à l'utilisateur de changer son mot de passe.

**Authentification** : Requise

**Paramètres** :
- `old_password` (string, requis) : Ancien mot de passe
- `new_password` (string, requis) : Nouveau mot de passe
- `new_password_confirm` (string, requis) : Confirmation du nouveau mot de passe

**Réponse** :
- `200` : Mot de passe changé avec succès
- `400` : Données invalides

## Endpoints utilisateurs

### GET /api/users/

Liste tous les utilisateurs avec pagination, filtrage et recherche.

**Authentification** : Requise

**Paramètres de requête** :
- `page` (int) : Numéro de page (défaut: 1)
- `page_size` (int) : Taille de page (défaut: 20)
- `is_active` (bool) : Filtrer par statut actif
- `is_verified` (bool) : Filtrer par statut vérifié
- `is_staff` (bool) : Filtrer par statut staff
- `search` (string) : Recherche dans username, email, first_name, last_name
- `ordering` (string) : Tri (ex: `-created_at`, `email`)

**Exemple de requête** :
```http
GET /api/users/?is_active=true&search=admin&ordering=-created_at&page=1&page_size=10
```

**Réponse (200)** :
```json
{
  "count": 25,
  "next": "http://localhost:8000/api/users/?page=2",
  "previous": null,
  "results": [
    {
      "id": 1,
      "username": "admin",
      "email": "admin@example.com",
      "first_name": "Admin",
      "last_name": "User",
      "is_active": true,
      "is_verified": true
    }
  ]
}
```

### POST /api/users/

Crée un nouvel utilisateur.

**Authentification** : Requise

**Paramètres** :
- `username` (string, requis) : Nom d'utilisateur unique
- `email` (string, requis) : Adresse email unique
- `first_name` (string) : Prénom
- `last_name` (string) : Nom de famille
- `phone` (string) : Numéro de téléphone
- `password` (string, requis) : Mot de passe
- `password_confirm` (string, requis) : Confirmation du mot de passe
- `is_active` (bool) : Statut actif (défaut: true)
- `is_verified` (bool) : Statut vérifié (défaut: false)

**Exemple de requête** :
```http
POST /api/users/
Content-Type: application/json

{
  "username": "nouvel_utilisateur",
  "email": "nouveau@example.com",
  "first_name": "Nouveau",
  "last_name": "Utilisateur",
  "password": "mot_de_passe_securise",
  "password_confirm": "mot_de_passe_securise"
}
```

**Réponse (201)** :
```json
{
  "id": 2,
  "username": "nouvel_utilisateur",
  "email": "nouveau@example.com",
  "first_name": "Nouveau",
  "last_name": "Utilisateur",
  "phone": "",
  "avatar": null,
  "is_active": true,
  "is_verified": false,
  "is_staff": false,
  "created_at": "2024-01-01T11:00:00Z",
  "updated_at": "2024-01-01T11:00:00Z"
}
```

### GET /api/users/{id}/

Retourne les détails d'un utilisateur spécifique.

**Authentification** : Requise

**Paramètres** :
- `id` (int) : ID de l'utilisateur

**Réponse (200)** :
```json
{
  "id": 1,
  "username": "utilisateur",
  "email": "utilisateur@example.com",
  "first_name": "Prénom",
  "last_name": "Nom",
  "phone": "+33123456789",
  "avatar": "http://localhost:8000/media/avatars/avatar.jpg",
  "is_active": true,
  "is_verified": true,
  "is_staff": false,
  "created_at": "2024-01-01T10:00:00Z",
  "updated_at": "2024-01-01T10:00:00Z"
}
```

### PUT /api/users/{id}/

Met à jour un utilisateur existant.

**Authentification** : Requise

**Paramètres** : Mêmes que POST /api/users/ (sauf password)

**Exemple de requête** :
```http
PUT /api/users/1/
Content-Type: application/json

{
  "first_name": "Nouveau prénom",
  "is_active": true
}
```

**Réponse (200)** : Objet utilisateur mis à jour

### DELETE /api/users/{id}/

Supprime un utilisateur.

**Authentification** : Requise

**Réponse (204)** : Pas de contenu

## Endpoints groupes

### GET /api/groups/

Liste tous les groupes.

**Authentification** : Requise

**Paramètres de requête** :
- `page`, `page_size` : Pagination
- `search` : Recherche dans name, description
- `ordering` : Tri

**Réponse (200)** :
```json
{
  "count": 5,
  "next": null,
  "previous": null,
  "results": [
    {
      "id": 1,
      "name": "Administrateurs",
      "description": "Groupe des administrateurs système",
      "user_count": 3,
      "created_at": "2024-01-01T10:00:00Z",
      "updated_at": "2024-01-01T10:00:00Z"
    }
  ]
}
```

### POST /api/groups/

Crée un nouveau groupe.

**Authentification** : Requise

**Paramètres** :
- `name` (string, requis) : Nom du groupe
- `description` (string) : Description du groupe

**Exemple de requête** :
```http
POST /api/groups/
Content-Type: application/json

{
  "name": "Développeurs",
  "description": "Groupe des développeurs de l'équipe"
}
```

**Réponse (201)** :
```json
{
  "id": 2,
  "name": "Développeurs",
  "description": "Groupe des développeurs de l'équipe",
  "user_count": 0,
  "created_at": "2024-01-01T11:00:00Z",
  "updated_at": "2024-01-01T11:00:00Z"
}
```

### GET /api/groups/{id}/

Retourne les détails d'un groupe.

**Authentification** : Requise

**Réponse (200)** :
```json
{
  "id": 1,
  "name": "Administrateurs",
  "description": "Groupe des administrateurs système",
  "user_count": 3,
  "created_at": "2024-01-01T10:00:00Z",
  "updated_at": "2024-01-01T10:00:00Z"
}
```

### PUT /api/groups/{id}/

Met à jour un groupe.

**Authentification** : Requise

### DELETE /api/groups/{id}/

Supprime un groupe.

**Authentification** : Requise

## Endpoints permissions

### GET /api/permissions/

Liste toutes les permissions.

**Authentification** : Requise

**Réponse (200)** :
```json
{
  "count": 8,
  "next": null,
  "previous": null,
  "results": [
    {
      "id": 1,
      "name": "Lecture des utilisateurs",
      "codename": "read_users",
      "description": "Permission de lecture sur les utilisateurs",
      "created_at": "2024-01-01T10:00:00Z",
      "updated_at": "2024-01-01T10:00:00Z"
    }
  ]
}
```

### POST /api/permissions/

Crée une nouvelle permission.

**Authentification** : Requise

**Paramètres** :
- `name` (string, requis) : Nom de la permission
- `codename` (string, requis) : Code unique de la permission
- `description` (string) : Description de la permission

**Exemple de requête** :
```http
POST /api/permissions/
Content-Type: application/json

{
  "name": "Écriture des rapports",
  "codename": "write_reports",
  "description": "Permission de création et modification des rapports"
}
```

### GET /api/permissions/{id}/

Retourne les détails d'une permission.

**Authentification** : Requise

### PUT /api/permissions/{id}/

Met à jour une permission.

**Authentification** : Requise

### DELETE /api/permissions/{id}/

Supprime une permission.

**Authentification** : Requise

## Journaux d'audit

### GET /api/permissions/audit-logs/

Liste les journaux d'audit avec filtrage.

**Authentification** : Requise

**Paramètres de requête** :
- `page`, `page_size` : Pagination
- `action` : Filtrer par type d'action (create, read, update, delete, login, logout)
- `user` : Filtrer par utilisateur (ID)
- `resource` : Filtrer par ressource
- `created_at__gte` : Date de début (ISO format)
- `created_at__lte` : Date de fin (ISO format)
- `ordering` : Tri

**Exemple de requête** :
```http
GET /api/permissions/audit-logs/?action=login&created_at__gte=2024-01-01T00:00:00Z&ordering=-created_at
```

**Réponse (200)** :
```json
{
  "count": 15,
  "next": null,
  "previous": null,
  "results": [
    {
      "id": 1,
      "user_email": "admin@example.com",
      "action": "login",
      "resource": "auth",
      "details": {},
      "ip_address": "192.168.1.100",
      "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
      "created_at": "2024-01-01T12:00:00Z"
    }
  ]
}
```

## Codes d'erreur

### Codes de statut HTTP

- `200` : Succès
- `201` : Créé avec succès
- `204` : Supprimé avec succès
- `400` : Requête invalide
- `401` : Non authentifié
- `403` : Accès interdit
- `404` : Ressource non trouvée
- `405` : Méthode non autorisée
- `500` : Erreur serveur

### Format des erreurs

**Erreur de validation (400)** :
```json
{
  "field_name": ["Message d'erreur spécifique au champ"],
  "non_field_errors": ["Message d'erreur général"]
}
```

**Erreur d'authentification (401)** :
```json
{
  "detail": "Informations d'authentification non fournies."
}
```

**Erreur de permission (403)** :
```json
{
  "detail": "Vous n'avez pas la permission d'effectuer cette action."
}
```

**Erreur de ressource (404)** :
```json
{
  "detail": "Non trouvé."
}
```

## Exemples d'intégration

### JavaScript (Fetch API)

```javascript
// Configuration de base
const API_BASE_URL = 'http://localhost:8000/api';
let authToken = null;

// Fonction de connexion
async function login(email, password) {
  try {
    const response = await fetch(`${API_BASE_URL}/auth/login/`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ email, password }),
    });
    
    if (response.ok) {
      const data = await response.json();
      authToken = data.token;
      localStorage.setItem('authToken', authToken);
      return data.user;
    } else {
      const error = await response.json();
      throw new Error(error.non_field_errors?.[0] || 'Erreur de connexion');
    }
  } catch (error) {
    console.error('Erreur de connexion:', error);
    throw error;
  }
}

// Fonction pour faire des requêtes authentifiées
async function authenticatedRequest(url, options = {}) {
  const token = authToken || localStorage.getItem('authToken');
  
  const defaultOptions = {
    headers: {
      'Content-Type': 'application/json',
      'Authorization': `Token ${token}`,
    },
  };
  
  const mergedOptions = {
    ...defaultOptions,
    ...options,
    headers: {
      ...defaultOptions.headers,
      ...options.headers,
    },
  };
  
  const response = await fetch(`${API_BASE_URL}${url}`, mergedOptions);
  
  if (!response.ok) {
    const error = await response.json();
    throw new Error(error.detail || 'Erreur de requête');
  }
  
  return response.json();
}

// Exemples d'utilisation
async function loadUsers() {
  try {
    const users = await authenticatedRequest('/users/');
    console.log('Utilisateurs:', users);
    return users;
  } catch (error) {
    console.error('Erreur lors du chargement des utilisateurs:', error);
  }
}

async function createUser(userData) {
  try {
    const newUser = await authenticatedRequest('/users/', {
      method: 'POST',
      body: JSON.stringify(userData),
    });
    console.log('Utilisateur créé:', newUser);
    return newUser;
  } catch (error) {
    console.error('Erreur lors de la création de l\'utilisateur:', error);
  }
}
```

### Python (requests)

```python
import requests
import json

class AuthentikAPI:
    def __init__(self, base_url='http://localhost:8000/api'):
        self.base_url = base_url
        self.token = None
        self.session = requests.Session()
    
    def login(self, email, password):
        """Connexion et récupération du token"""
        response = self.session.post(
            f'{self.base_url}/auth/login/',
            json={'email': email, 'password': password}
        )
        
        if response.status_code == 200:
            data = response.json()
            self.token = data['token']
            self.session.headers.update({
                'Authorization': f'Token {self.token}'
            })
            return data['user']
        else:
            raise Exception(f'Erreur de connexion: {response.text}')
    
    def get_users(self, **params):
        """Récupérer la liste des utilisateurs"""
        response = self.session.get(
            f'{self.base_url}/users/',
            params=params
        )
        response.raise_for_status()
        return response.json()
    
    def create_user(self, user_data):
        """Créer un nouvel utilisateur"""
        response = self.session.post(
            f'{self.base_url}/users/',
            json=user_data
        )
        response.raise_for_status()
        return response.json()
    
    def get_user(self, user_id):
        """Récupérer un utilisateur par ID"""
        response = self.session.get(f'{self.base_url}/users/{user_id}/')
        response.raise_for_status()
        return response.json()
    
    def update_user(self, user_id, user_data):
        """Mettre à jour un utilisateur"""
        response = self.session.put(
            f'{self.base_url}/users/{user_id}/',
            json=user_data
        )
        response.raise_for_status()
        return response.json()
    
    def delete_user(self, user_id):
        """Supprimer un utilisateur"""
        response = self.session.delete(f'{self.base_url}/users/{user_id}/')
        response.raise_for_status()
        return True

# Exemple d'utilisation
api = AuthentikAPI()

# Connexion
user = api.login('admin@example.com', 'password')
print(f'Connecté en tant que: {user["email"]}')

# Lister les utilisateurs
users = api.get_users(is_active=True)
print(f'Nombre d\'utilisateurs actifs: {users["count"]}')

# Créer un utilisateur
new_user = api.create_user({
    'username': 'test_user',
    'email': 'test@example.com',
    'first_name': 'Test',
    'last_name': 'User',
    'password': 'secure_password',
    'password_confirm': 'secure_password'
})
print(f'Utilisateur créé: {new_user["email"]}')
```

### React Hook personnalisé

```javascript
import { useState, useEffect, useCallback } from 'react';

export const useAuthentikAPI = () => {
  const [token, setToken] = useState(localStorage.getItem('authToken'));
  const [user, setUser] = useState(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);

  const apiRequest = useCallback(async (endpoint, options = {}) => {
    const url = `http://localhost:8000/api${endpoint}`;
    const config = {
      headers: {
        'Content-Type': 'application/json',
        ...(token && { Authorization: `Token ${token}` }),
      },
      ...options,
    };

    try {
      const response = await fetch(url, config);
      
      if (!response.ok) {
        const errorData = await response.json();
        throw new Error(errorData.detail || 'Erreur de requête');
      }
      
      return await response.json();
    } catch (err) {
      setError(err.message);
      throw err;
    }
  }, [token]);

  const login = useCallback(async (email, password) => {
    setLoading(true);
    setError(null);
    
    try {
      const data = await apiRequest('/auth/login/', {
        method: 'POST',
        body: JSON.stringify({ email, password }),
      });
      
      setToken(data.token);
      setUser(data.user);
      localStorage.setItem('authToken', data.token);
      
      return data.user;
    } catch (err) {
      throw err;
    } finally {
      setLoading(false);
    }
  }, [apiRequest]);

  const logout = useCallback(async () => {
    try {
      await apiRequest('/auth/logout/', { method: 'POST' });
    } finally {
      setToken(null);
      setUser(null);
      localStorage.removeItem('authToken');
    }
  }, [apiRequest]);

  const getUsers = useCallback(async (params = {}) => {
    const queryString = new URLSearchParams(params).toString();
    const endpoint = queryString ? `/users/?${queryString}` : '/users/';
    return await apiRequest(endpoint);
  }, [apiRequest]);

  const createUser = useCallback(async (userData) => {
    return await apiRequest('/users/', {
      method: 'POST',
      body: JSON.stringify(userData),
    });
  }, [apiRequest]);

  const updateUser = useCallback(async (userId, userData) => {
    return await apiRequest(`/users/${userId}/`, {
      method: 'PUT',
      body: JSON.stringify(userData),
    });
  }, [apiRequest]);

  const deleteUser = useCallback(async (userId) => {
    return await apiRequest(`/users/${userId}/`, {
      method: 'DELETE',
    });
  }, [apiRequest]);

  return {
    token,
    user,
    loading,
    error,
    login,
    logout,
    getUsers,
    createUser,
    updateUser,
    deleteUser,
  };
};
```

## SDK et bibliothèques

### Bibliothèques recommandées

#### JavaScript/Node.js
- **axios** : Client HTTP avec support des intercepteurs
- **fetch** : API native du navigateur
- **swagger-js** : Génération automatique du client à partir de l'OpenAPI

#### Python
- **requests** : Client HTTP simple et efficace
- **httpx** : Client HTTP moderne avec support async
- **openapi-generator** : Génération automatique du client

#### Autres langages
- **Java** : OkHttp, Retrofit
- **C#** : HttpClient, RestSharp
- **Go** : net/http, go-resty
- **PHP** : Guzzle, cURL

### Génération automatique du client

Vous pouvez générer automatiquement un client SDK à partir de la spécification OpenAPI :

```bash
# Installer openapi-generator
npm install -g @openapi-generator/cli

# Générer le client JavaScript
openapi-generator generate \
  -i http://localhost:8000/api/schema/ \
  -g javascript \
  -o ./client-js

# Générer le client Python
openapi-generator generate \
  -i http://localhost:8000/api/schema/ \
  -g python \
  -o ./client-python
```

---

## Conclusion

L'API REST d'Authentik IAM offre une interface complète et flexible pour intégrer la gestion des identités dans vos applications. Avec sa documentation interactive et ses exemples d'intégration, vous pouvez rapidement commencer à développer.

Pour plus d'informations, consultez la documentation interactive à l'adresse `/api/docs/` ou contactez l'équipe de développement.
