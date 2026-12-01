# Configure n8n for Smart Restaurant (run from the project root, n8n container started):
#   powershell -ExecutionPolicy Bypass -File n8n\setup-n8n.ps1
#
# 1. creates/updates the "Restaurant webhook secret" Header Auth credential
#    from N8N_WEBHOOK_SECRET in the root .env file;
# 2. imports n8n/workflows/new-order-notification.json;
# 3. publishes (activates) the workflow and restarts n8n.
# Re-running it is safe: the credential and the workflow keep the same ids.

$ErrorActionPreference = "Stop"
$container = "restaurant-n8n"
$envFile = Join-Path $PSScriptRoot "..\.env"

if (-not (Test-Path $envFile)) {
    throw "Fichier .env introuvable a la racine du projet. Copiez .env.example en .env."
}

$secretLine = Get-Content $envFile | Where-Object { $_ -match '^\s*N8N_WEBHOOK_SECRET\s*=' } | Select-Object -First 1
if (-not $secretLine) { throw "N8N_WEBHOOK_SECRET manquant dans .env" }
$secret = ($secretLine -split '=', 2)[1].Trim()
if (-not $secret -or $secret -like "change-me*") {
    throw "Definissez une vraie valeur pour N8N_WEBHOOK_SECRET dans .env (et la meme dans backend/.env)."
}

$running = docker ps --filter "name=^$container$" --format "{{.Names}}"
if ($running -ne $container) {
    throw "Le conteneur $container ne tourne pas. Lancez d'abord : docker compose up -d"
}

Write-Host "1/3 Identifiant Header Auth..."
$credential = ConvertTo-Json -Compress -Depth 5 @(
    @{
        id   = "RestoWebhookAuth"
        name = "Restaurant webhook secret"
        type = "httpHeaderAuth"
        data = @{ name = "X-Webhook-Secret"; value = $secret }
    }
)
$credFile = [System.IO.Path]::GetTempFileName()
try {
    [System.IO.File]::WriteAllText($credFile, $credential, (New-Object System.Text.UTF8Encoding $false))
    docker cp $credFile "${container}:/tmp/restaurant-cred.json" | Out-Null
} finally {
    Remove-Item $credFile -Force
}
docker exec $container sh -c "n8n import:credentials --input=/tmp/restaurant-cred.json; status=`$?; rm -f /tmp/restaurant-cred.json; exit `$status"
if ($LASTEXITCODE -ne 0) { throw "Import de l'identifiant echoue" }

Write-Host "2/3 Import du workflow..."
docker exec $container n8n import:workflow --input=/workflows/new-order-notification.json
if ($LASTEXITCODE -ne 0) { throw "Import du workflow echoue" }

Write-Host "3/3 Publication du workflow et redemarrage de n8n..."
docker exec $container n8n publish:workflow --id=SmartRestoOrders
if ($LASTEXITCODE -ne 0) { throw "Publication du workflow echouee" }
docker restart $container | Out-Null

Write-Host ""
Write-Host "OK. Ouvrez http://localhost:5678 pour :"
Write-Host " - configurer un identifiant SMTP sur les noeuds 'E-mail au restaurant' et 'Confirmation au client'"
Write-Host " - remplacer restaurant@example.com par votre adresse"
Write-Host "URL du webhook (backend/.env) : http://localhost:5678/webhook/new-order"
