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
   Au démarrage, l'API applique les **migrations Alembic** (`backend/migrations/`) : la base est
   créée ou mise à jour automatiquement, sans perte de données. Une base créée avant Alembic est
   reconnue et mise à niveau.

   Après une modification d'un modèle (`app/models/`), créer une migration :

   ```powershell
   venv\Scripts\python -m alembic revision --autogenerate -m "description du changement"
   ```

## Espace personnel et code d'accès

Le personnel et les gérants se connectent dans l'application (**Espace personnel**) avec le code
`ADMIN_API_KEY` défini dans `backend\.env`. Ce code est envoyé dans l'en-tête `X-Admin-Key`.

- **Gestion du menu** : créer, modifier, ordonner et supprimer les catégories ; ajouter des plats
  avec nom, description, prix en FCFA, photo, ordre d'affichage ; les rendre disponibles ou
  indisponibles d'un geste.
- **Photos des plats** : « Choisir une photo » (galerie ou fichier), « Prendre une photo » (appareil
  photo, sur téléphone) ou coller un lien `https://`. Formats JPEG, PNG ou WebP, 8 Mo maximum
  (`MAX_IMAGE_MB`). Les fichiers sont rangés dans `backend/media/products/` (`MEDIA_DIR`), servis
  sur `/media/...`, et supprimés quand la photo est remplacée ou le plat supprimé.
- Un plat déjà commandé ne peut pas être supprimé (historique des commandes) : on le rend indisponible.
- Une catégorie ne peut être supprimée que si elle est vide.
- Sans code (`ADMIN_API_KEY` vide), les routes ne sont pas protégées : réservé au développement.
- Ce code unique est une protection minimale de MVP : des comptes individuels avec rôles devront
  le remplacer avant une utilisation réelle.

6. **Configurer n8n** (une seule fois) — depuis la racine du projet :

   ```powershell
   powershell -ExecutionPolicy Bypass -File n8n\setup-n8n.ps1
   ```

   Le script crée l'identifiant « Restaurant webhook secret » à partir de `.env`, importe les
   workflows, publie **Smart Restaurant - Notifications WhatsApp** et redémarre n8n.

   Il reste à configurer WhatsApp Business (compte Meta, 3 modèles de messages, identifiants
   dans n8n) : suivez le guide **[n8n/WHATSAPP.md](n8n/WHATSAPP.md)**.

   Variante e-mail (SMTP) : workflow **Smart Restaurant - Notifications commandes**, sur
   `/webhook/new-order-email`, importé mais non publié.

## Frontend Flutter

Application unique (web + Android) dans `frontend/` : parcours client (menu, panier, commande)
et espace personnel (tableau de bord).

```powershell
cd frontend
flutter pub get
flutter run -d chrome --web-port 4200 --dart-define=API_URL=http://localhost:8001
```

- En développement, l'API accepte Flutter web sur n'importe quel port local (`CORS_ORIGIN_REGEX`).
- Émulateur Android : `--dart-define=API_URL=http://10.0.2.2:8001`.
- Téléphone réel (même Wi-Fi) : lancez l'API avec `--host 0.0.0.0` et utilisez l'IP du PC,
  par exemple `--dart-define=API_URL=http://192.168.1.20:8001`.
- Nom affiché sur l'accueil : `--dart-define=RESTAURANT_NAME="Chez Ama"`.
- Sans photo, chaque plat s'affiche avec un dégradé et une icône selon sa catégorie.
- Tests : `flutter test`.

## Lancer l'API dans Docker (optionnel)

```powershell
docker compose --profile api up -d --build
```

L'API est alors servie sur http://localhost:8001 et appelle n8n via le réseau Docker.
N'utilisez pas en même temps l'API locale (uvicorn) et l'API Docker : elles prennent le même port.
Pour remplir la base depuis le conteneur : `docker exec restaurant-api python seed.py`.
Les photos des plats sont gardées dans le volume Docker `restaurant_media`.

## Tests

```powershell
cd backend
venv\Scripts\python -m pytest -q
```

Les tests utilisent une base SQLite en mémoire et n'appellent jamais n8n : ni Docker ni
PostgreSQL ne sont nécessaires.

## Endpoints

Documentation interactive : http://localhost:8001/docs

🔒 = code d'accès personnel requis (en-tête `X-Admin-Key`), réponse **401** sinon.

| Méthode | URL | Rôle | Description |
|---|---|---|---|
| GET | `/categories/` | Client | Catégories, dans l'ordre du menu |
| GET | `/categories/{id}` | Client | Une catégorie |
| POST | `/categories/` | 🔒 Gérant | Créer une catégorie (nom, description, ordre) |
| PATCH | `/categories/{id}` | 🔒 Gérant | Modifier une catégorie |
| DELETE | `/categories/{id}` | 🔒 Gérant | Supprimer une catégorie vide (409 sinon) |
| GET | `/products/?category_id=&available_only=` | Client | Menu, dans l'ordre, filtrable |
| GET | `/products/{id}` | Client | Un produit |
| POST | `/products/` | 🔒 Gérant | Créer un produit |
| PATCH | `/products/{id}` | 🔒 Gérant | Modifier prix, disponibilité, description, photo, ordre… |
| DELETE | `/products/{id}` | 🔒 Gérant | Supprimer un produit jamais commandé (409 sinon) |
| POST | `/products/{id}/image` | 🔒 Gérant | Envoyer la photo (multipart, champ `file`) |
| DELETE | `/products/{id}/image` | 🔒 Gérant | Retirer la photo |
| GET | `/tables/` | Client | Liste des tables |
| GET | `/tables/{id}` | Client | Une table |
| POST | `/tables/` | 🔒 Gérant | Créer une table |
| PATCH | `/tables/{id}` | 🔒 Gérant | Modifier capacité ou disponibilité |
| GET | `/customers/` | 🔒 Personnel | Liste des clients |
| GET | `/customers/{id}` | 🔒 Personnel | Un client |
| POST | `/customers/` | 🔒 Personnel | Créer un client |
| **POST** | **`/orders/`** | **Client** | **Passer une commande** |
| GET | `/orders/?status=` | 🔒 Personnel | Liste des commandes, filtrable par statut |
| GET | `/orders/{id}` | 🔒 Personnel | Détail d'une commande |
| PATCH | `/orders/{id}/status` | 🔒 Personnel | Changer le statut |
| GET | `/auth/check` | 🔒 Personnel | Vérifier le code d'accès |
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
| `order.created` | Nouvelle commande → WhatsApp au restaurant + confirmation WhatsApp au client |
| `order.status_changed` | Changement de statut → WhatsApp au client quand la commande est **prête** |

Contenu envoyé : `event`, `order_id`, `status`, `total_amount`, `created_at`, `updated_at`,
`customer {name, phone, email}`, `table_number`, `items [{product_name, quantity, unit_price, subtotal}]`.

Laisser `N8N_WEBHOOK_URL` vide dans `backend\.env` désactive les notifications.

## Démo de bout en bout

1. `docker compose up -d`, puis lancer l'API (étape 5) et remplir la base avec `seed.py`.
2. Sur http://localhost:8001/docs, appeler `GET /products/` et `GET /tables/` pour récupérer des identifiants.
3. Appeler `POST /orders/` avec l'exemple ci-dessus : le total est calculé par le serveur.
4. Dans n8n, menu **Executions** : l'exécution du workflow apparaît, et les messages WhatsApp partent si WhatsApp Business est configuré.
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
