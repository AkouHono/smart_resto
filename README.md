# Smart Restaurant Ordering & Automation Platform — MVP

Plateforme web de commande pour restaurant : le client consulte le menu numérique et passe
commande, le personnel suit les commandes sur un tableau de bord, et n8n envoie des
notifications automatiques.

> État actuel : **backend terminé** (API FastAPI + PostgreSQL + n8n). Le frontend est réalisé en
> **Flutter** (web + Android) au lieu d'Angular : le menu est en place, le panier et le tableau de bord
> sont en cours.

## Architecture

```
Client    → Angular → API FastAPI → PostgreSQL
                      API FastAPI → webhook → n8n → e-mails (restaurant + client)
Personnel → Tableau de bord Angular → API FastAPI
```

| Composant | Technologie | Port local |
|---|---|---|
| API REST | Python 3.11, FastAPI, SQLAlchemy 2 | **8001** |
| Base de données | PostgreSQL 17 (Docker) | 5432 |
| Automatisation | n8n 2.21.5 (Docker) | 5678 |
| Documentation API | Swagger / OpenAPI | http://localhost:8001/docs |

Règles métier garanties par le backend :

- les prix envoyés par le navigateur sont ignorés : **le backend recalcule tout** depuis la base ;
- une commande et ses articles sont enregistrés dans **une seule transaction** ;
- le prix unitaire est copié dans chaque article : l'historique ne change pas si le prix du produit change ;
- la notification part **après** l'enregistrement, en tâche de fond : si n8n est en panne, la commande reste valide.

## Prérequis

- Docker Desktop
- Python 3.11
- Git

## Installation (Windows / PowerShell)

Toutes les commandes se lancent depuis la racine du projet, sauf indication contraire.

1. **Fichiers de configuration**

   ```powershell
   Copy-Item .env.example .env
   Copy-Item backend\.env.example backend\.env
   ```

   Dans `.env`, remplacez `N8N_ENCRYPTION_KEY` et `N8N_WEBHOOK_SECRET` par des valeurs aléatoires :

   ```powershell
   [guid]::NewGuid().ToString("N") + [guid]::NewGuid().ToString("N")
   ```

   Mettez **la même valeur** de `N8N_WEBHOOK_SECRET` dans `backend\.env`.
   Ne changez plus `N8N_ENCRYPTION_KEY` ensuite : elle chiffre les identifiants enregistrés dans n8n.

2. **Démarrer PostgreSQL et n8n**

   ```powershell
   docker compose up -d
   ```

3. **Environnement Python**

   ```powershell
   cd backend
   python -m venv venv
   venv\Scripts\python -m pip install -r requirements-dev.txt
   ```

4. **Données de démo** (4 catégories, 15 produits en FCFA dont 1 indisponible, 8 tables)

   ```powershell
   venv\Scripts\python seed.py
   ```

   Le script peut être relancé sans créer de doublons. `seed.py --reset` vide d'abord **toutes**
   les données (commandes comprises).

5. **Lancer l'API**

   ```powershell
   venv\Scripts\python -m uvicorn app.main:app --reload --port 8001
   ```

   Le port 8000 n'est pas utilisé, car il est souvent déjà pris par un autre service.
   Les tables sont créées automatiquement au démarrage.

6. **Configurer n8n** (une seule fois) — depuis la racine du projet :

   ```powershell
   powershell -ExecutionPolicy Bypass -File n8n\setup-n8n.ps1
   ```

   Le script crée l'identifiant « Restaurant webhook secret » à partir de `.env`, importe le
   workflow `n8n/workflows/new-order-notification.json`, le publie et redémarre n8n.

   Il reste à faire à la main sur http://localhost:5678 (créez le compte propriétaire à la première visite) :
   - ouvrir le workflow **Smart Restaurant - Notifications commandes** ;
   - dans les nœuds **E-mail au restaurant** et **Confirmation au client**, créer un identifiant
     **SMTP** (par exemple Gmail avec un mot de passe d'application) ;
   - remplacer `restaurant@example.com` par votre adresse, puis enregistrer et publier.

## Frontend Flutter

Application unique (web + Android) dans `frontend/` : parcours client (menu, panier, commande)
et espace personnel (tableau de bord).

```powershell
cd frontend
flutter pub get
flutter run -d chrome --web-port 4200 --dart-define=API_URL=http://localhost:8001
```

- Le port **4200** est celui autorisé par `CORS_ORIGINS` dans `backend\.env`.
- Émulateur Android : `--dart-define=API_URL=http://10.0.2.2:8001`.
- Téléphone réel (même Wi-Fi) : lancez l'API avec `--host 0.0.0.0` et utilisez l'IP du PC,
  par exemple `--dart-define=API_URL=http://192.168.1.20:8001`.
- Tests : `flutter test`.

## Lancer l'API dans Docker (optionnel)

```powershell
docker compose --profile api up -d --build
```

L'API est alors servie sur http://localhost:8001 et appelle n8n via le réseau Docker.
N'utilisez pas en même temps l'API locale (uvicorn) et l'API Docker : elles prennent le même port.
Pour remplir la base depuis le conteneur : `docker exec restaurant-api python seed.py`.

## Tests

```powershell
cd backend
venv\Scripts\python -m pytest -q
```

Les tests utilisent une base SQLite en mémoire et n'appellent jamais n8n : ni Docker ni
PostgreSQL ne sont nécessaires.

## Endpoints

Documentation interactive : http://localhost:8001/docs

| Méthode | URL | Rôle | Description |
|---|---|---|---|
| GET | `/categories/` | Client | Liste des catégories |
| GET | `/categories/{id}` | Client | Une catégorie |
| POST | `/categories/` | Admin | Créer une catégorie |
| PATCH | `/categories/{id}` | Admin | Renommer une catégorie |
| GET | `/products/?category_id=&available_only=` | Client | Menu, filtrable |
| GET | `/products/{id}` | Client | Un produit |
| POST | `/products/` | Admin | Créer un produit |
| PATCH | `/products/{id}` | Admin | Modifier prix, disponibilité, nom… |
| GET | `/tables/` | Client / Admin | Liste des tables |
| GET | `/tables/{id}` | Client / Admin | Une table |
| POST | `/tables/` | Admin | Créer une table |
| PATCH | `/tables/{id}` | Admin | Modifier capacité ou disponibilité |
| GET | `/customers/` | Admin | Liste des clients |
| GET | `/customers/{id}` | Admin | Un client |
| POST | `/customers/` | Admin | Créer un client |
| **POST** | **`/orders/`** | **Client** | **Passer une commande** |
| GET | `/orders/?status=` | Personnel | Liste des commandes, filtrable par statut |
| GET | `/orders/{id}` | Personnel | Détail d'une commande |
| PATCH | `/orders/{id}/status` | Personnel | Changer le statut |
| GET | `/health` | — | L'API répond |
| GET | `/health/db` | — | La base répond (503 sinon) |

### Passer une commande

```json
POST /orders/
{
  "customer": { "name": "Awa", "phone": "0700000001", "email": "awa@example.com" },
  "table_id": 3,
  "items": [
    { "product_id": 5, "quantity": 2 },
    { "product_id": 10, "quantity": 1 }
  ]
}
```

- `table_id` et `email` sont facultatifs ;
- un client déjà connu (même téléphone ou même e-mail) est réutilisé ;
- un même produit envoyé deux fois est fusionné en une ligne ;
- erreurs : **404** produit ou table inconnus, **409** produit indisponible, **422** données invalides.

### Cycle des statuts

```
pending (En attente) → preparing (En préparation) → ready (Prête) → completed (Terminée)
```

On ne peut ni sauter une étape ni revenir en arrière (réponse **409**).

### Notifications n8n

L'API envoie un `POST` à `N8N_WEBHOOK_URL`, avec l'en-tête `X-Webhook-Secret`, pour deux événements :

| Événement | Quand |
|---|---|
| `order.created` | Nouvelle commande → e-mail au restaurant + confirmation au client s'il a donné un e-mail |
| `order.status_changed` | Changement de statut (reçu par n8n, non utilisé pour l'instant) |

Contenu envoyé : `event`, `order_id`, `status`, `total_amount`, `created_at`, `updated_at`,
`customer {name, phone, email}`, `table_number`, `items [{product_name, quantity, unit_price, subtotal}]`.

Laisser `N8N_WEBHOOK_URL` vide dans `backend\.env` désactive les notifications.

## Démo de bout en bout

1. `docker compose up -d`, puis lancer l'API (étape 5) et remplir la base avec `seed.py`.
2. Sur http://localhost:8001/docs, appeler `GET /products/` et `GET /tables/` pour récupérer des identifiants.
3. Appeler `POST /orders/` avec l'exemple ci-dessus : le total est calculé par le serveur.
4. Dans n8n, menu **Executions** : l'exécution du workflow apparaît, et les e-mails partent si le SMTP est configuré.
5. Appeler `PATCH /orders/{id}/status` avec `preparing`, puis `ready`, puis `completed`.
6. Redémarrer l'API et appeler `GET /orders/{id}` : la commande est toujours là.

## Structure

```
backend/
  app/
    core_config.py        variables d'environnement
    database/             moteur SQLAlchemy et session
    models/               tables de la base
    schemas/              validation Pydantic (entrées et sorties)
    routes/               endpoints REST
    services/             règles métier (commandes, notifications)
    main.py               application FastAPI
  tests/                  tests pytest
  seed.py                 données de démo
  Dockerfile
n8n/
  workflows/              workflow n8n importable
  setup-n8n.ps1           configuration automatique de n8n
docker-compose.yml
```

## Limites connues du MVP

- **Aucune authentification** : les routes admin et personnel sont ouvertes. À sécuriser avant toute utilisation réelle.
- Pas de paiement en ligne, de livraison, de gestion de stock ni de fidélité (hors périmètre).
- Les tables sont créées au démarrage (`create_all`) : il faudra passer à des migrations Alembic dès que le schéma évoluera.
- Les notifications sont envoyées une seule fois, sans nouvelle tentative si n8n est indisponible.
