# Notifications WhatsApp — guide de mise en place

Workflow : `n8n/workflows/whatsapp-notifications.json` (« Smart Restaurant - Notifications WhatsApp »).

```
Webhook (secret) → Configuration → Préparer les messages → Nouvelle commande ?
                                                            ├─ oui → WhatsApp au restaurant
                                                            │      → Client joignable ? → Confirmation au client
                                                            └─ non → Commande prête ? → Prévenir le client
```

| Événement envoyé par l'API | Message WhatsApp | Destinataire | Modèle Meta |
|---|---|---|---|
| `order.created` | Nouvelle commande avec table, client, articles, total | Restaurant | `nouvelle_commande` |
| `order.created` | Confirmation de la commande | Client | `commande_recue` |
| `order.status_changed` → `ready` | « Votre commande est prête » | Client | `commande_prete` |

Le nœud **Préparer les messages** met les numéros au format international : un numéro togolais
à 8 chiffres (`91 23 45 67`) devient `22891234567`. Un numéro invalide n'envoie rien au client.

## Pourquoi l'API officielle de Meta

On utilise **WhatsApp Business Cloud API** (nœud WhatsApp intégré à n8n). Les solutions non
officielles qui pilotent WhatsApp Web (WAHA, Evolution API…) sont plus simples à brancher, mais
elles sont contraires aux conditions de WhatsApp : le numéro du restaurant risque d'être **banni**.

Ce que cela implique :

- un message envoyé à l'initiative du restaurant doit utiliser un **modèle (template) approuvé**
  par Meta — d'où les trois modèles ci-dessous ;
- les messages « Utilité » (confirmations de commande) sont **facturés par Meta** selon le pays ;
  consultez la grille tarifaire WhatsApp Business avant la mise en production ;
- en développement, le **numéro de test** fourni par Meta permet d'envoyer gratuitement des
  messages à 5 numéros que vous avez vérifiés.

## Étape 1 — Compte Meta (à faire par vous)

1. Créez un compte sur https://developers.facebook.com et une **application** de type *Business*.
2. Ajoutez le produit **WhatsApp** à l'application. Meta crée un compte WhatsApp Business et un
   **numéro de test**.
3. Dans **WhatsApp > API Setup**, notez :
   - le **Phone number ID** (identifiant du numéro qui envoie) ;
   - le **WhatsApp Business Account ID** ;
   - le **jeton d'accès**. Le jeton temporaire expire après 24 h : pour un usage durable, créez un
     *System User* dans Meta Business Suite et générez un jeton permanent avec les permissions
     `whatsapp_business_messaging` et `whatsapp_business_management`.
4. Dans **To**, ajoutez et vérifiez votre numéro WhatsApp (celui du restaurant) et ceux de vos
   testeurs.

## Étape 2 — Créer les 3 modèles de messages

Dans **WhatsApp Manager > Modèles de messages**, créez chaque modèle avec la catégorie
**Utilité** et la langue **Français (fr)**. Copiez le texte exactement (les `{{1}}`, `{{2}}`…
sont remplis par n8n, dans cet ordre).

**`nouvelle_commande`** — pour le restaurant

```
🛎️ Nouvelle commande n°{{1}}

📍 {{2}}
👤 Client : {{3}}
🍽️ Articles : {{4}}
💰 Total : {{5}}

Merci de lancer la préparation.
```
Exemples demandés par Meta : `12`, `Table 3`, `Kossi (91 23 45 67)`, `2 x Garba, 1 x Bissap`, `5 000 FCFA`

**`commande_recue`** — confirmation au client

```
Bonjour {{1}}, nous avons bien reçu votre commande n°{{2}} : {{3}}.
Total : {{4}}.
Nous vous prévenons dès qu'elle est prête. Merci !
```
Exemples : `Kossi`, `12`, `2 x Garba, 1 x Bissap`, `5 000 FCFA`

**`commande_prete`** — commande prête

```
Bonjour {{1}}, votre commande n°{{2}} est prête ! {{3}}. Bon appétit !
```
Exemples : `Kossi`, `12`, `Elle vous sera servie à la table 3`

L'approbation prend en général de quelques minutes à quelques heures. Si vous changez un nom de
modèle, changez-le aussi dans le champ **Template** du nœud correspondant (format `nom|fr`).

## Étape 3 — Configurer n8n

1. Depuis la racine du projet :

   ```powershell
   powershell -ExecutionPolicy Bypass -File n8n\setup-n8n.ps1
   ```

   Le script importe le workflow WhatsApp, le publie sur `/webhook/new-order` et dépublie l'ancien
   workflow e-mail (toujours disponible sur `/webhook/new-order-email`).

2. Sur http://localhost:5678, ouvrez **Smart Restaurant - Notifications WhatsApp** :
   - nœud **Configuration** : remplacez `228XXXXXXXX` par le numéro WhatsApp du restaurant
     (indicatif sans `+`, par exemple `22890112233`) ;
   - nœud **WhatsApp au restaurant** : *Credential* → **Create new** → type **WhatsApp API** →
     collez le jeton d'accès et le Business Account ID ; nommez-le
     « WhatsApp Business (restaurant) » ;
   - dans les **3 nœuds WhatsApp** : choisissez ce credential, puis le **Sender Phone Number** dans
     la liste (il remplace `REMPLACER_PAR_LE_PHONE_NUMBER_ID`) et vérifiez le **Template** ;
   - **Save**, puis **Publish**.

3. Dans `backend\.env`, l'URL doit être `N8N_WEBHOOK_URL=http://localhost:5678/webhook/new-order`
   (déjà le cas par défaut).

## Étape 4 — Tester

1. Lancez l'API et l'application Flutter, puis passez une commande avec **votre** numéro
   WhatsApp (vérifié à l'étape 1).
2. Vous recevez la confirmation ; le numéro du restaurant reçoit la nouvelle commande.
3. Dans l'espace personnel, passez la commande à **Prête** : vous recevez « Votre commande est prête ».
4. En cas de problème, ouvrez **Executions** dans n8n : chaque nœud affiche l'erreur renvoyée par
   Meta (modèle non approuvé, numéro non vérifié, jeton expiré…). Bouton **Copy to editor** pour
   rejouer l'exécution avec les vraies données.

Les nœuds WhatsApp sont réglés sur *Continue on error* : si l'envoi au restaurant échoue, la
confirmation au client part quand même. Et quoi qu'il arrive dans n8n, la commande reste
enregistrée par l'API.
