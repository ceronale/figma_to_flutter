# Smoke endpoints API sistematica (local) — mapeo Flutter
# Uso: powershell -File tool/api/smoke-endpoints.ps1
param(
    [string]$BaseUrl = "http://127.0.0.1:8091",
    [string]$Carnet = "OF-10421",
    [string]$Correo = "ana.torres@example.com",
    [string]$IdClte = "V-14555666-7",
    [string]$Periodo = "2026-11"
)

$ErrorActionPreference = "Continue"
$headers = @{
    Authorization = "Bearer local-dev"
    Accept        = "application/json"
}

function Invoke-ApiGet([string]$Path) {
    $uri = "$BaseUrl$Path"
    try {
        $resp = Invoke-WebRequest -Uri $uri -Headers $headers -UseBasicParsing -TimeoutSec 60
        $json = $resp.Content | ConvertFrom-Json
        $count = $null
        if ($null -ne $json.data) {
            if ($json.data -is [System.Collections.IEnumerable] -and -not ($json.data -is [string])) {
                $count = @($json.data).Count
            } else {
                $count = 1
            }
        }
        [pscustomobject]@{
            ok      = ($resp.StatusCode -eq 200 -and $json.code -eq 0)
            status  = [int]$resp.StatusCode
            code    = $json.code
            message = $json.message
            count   = $count
            path    = $Path
            error   = $null
        }
    } catch {
        $status = $null
        $bodyCode = $null
        $bodyMsg = $null
        try {
            $exResp = $_.Exception.Response
            if ($exResp) {
                $status = [int]$exResp.StatusCode
                $reader = New-Object System.IO.StreamReader($exResp.GetResponseStream())
                $raw = $reader.ReadToEnd()
                $reader.Close()
                if ($raw) {
                    $j = $raw | ConvertFrom-Json
                    $bodyCode = $j.code
                    $bodyMsg = $j.message
                }
            }
        } catch {}
        [pscustomobject]@{
            ok      = $false
            status  = $status
            code    = $bodyCode
            message = $bodyMsg
            count   = $null
            path    = $Path
            error   = $_.Exception.Message
        }
    }
}

$paths = @(
    # Health / docs
    "/actuator/health/readiness",
    "/openapi.yaml",

    # Dims (filtros / selects Flutter)
    "/dim-status?page=1&limit=20",
    "/dim-acciones-comerciales?page=1&limit=20",
    "/dim-tipos-contacto?page=1&limit=20",
    "/dim-grupos-economicos?page=1&limit=20",
    "/dim-mega-grupos-economicos?page=1&limit=20",
    "/dim-oficiales?page=1&limit=20",
    "/dim-hh?page=1&limit=20",
    "/dim-status-especificos?page=1&limit=20",
    "/dim-status-accion-comercial?page=1&limit=20",

    # Oficial APIs 1–7 (pantallas CRM)
    "/oficiales/$Carnet/cartera?correo=$Correo&page=1&limit=5",
    "/oficiales/$Carnet/totales?correo=$Correo&periodo=$Periodo",
    "/oficiales/$Carnet/totales-accion-vs-status?correo=$Correo&page=1&limit=20",
    "/oficiales/$Carnet/totales-por-accion?correo=$Correo&page=1&limit=20",
    "/oficiales/$Carnet/resumen-clientes?correo=$Correo&page=1&limit=20",
    "/oficiales/$Carnet/seguimiento-clientes?correo=$Correo&page=1&limit=20",
    "/oficiales/$Carnet/oportunidades?correo=$Correo&page=1&limit=20",
    "/oficiales/$Carnet/gestiones?correo=$Correo&page=1&limit=20",

    # Agenda / formularios
    "/visitas-mensuales?carnetOficial=$Carnet&correo=$Correo&page=1&limit=20",
    "/visitas-mensuales-hist?carnetOficial=$Carnet&correo=$Correo&page=1&limit=20",
    "/formularios-accion-comercial?carnetOficial=$Carnet&correo=$Correo&page=1&limit=20",
    "/bitacoras-accion-comercial?carnetOficial=$Carnet&correo=$Correo&page=1&limit=20",

    # Detalle cliente / satélites
    # Nota: GET /clientes/{id} normaliza quitando guiones (RN-068) y el seed guarda con guiones → 404.
    # Usar listado / cartera / satélites con idClte tal cual en query (sin normalize path).
    "/clientes?carnetOficial=$Carnet&correo=$Correo&page=1&limit=20",
    "/perfiles-cliente?carnetOficial=$Carnet&correo=$Correo&page=1&limit=20",
    "/cliente-productos?idClte=$IdClte&correo=$Correo&carnetOficial=$Carnet&page=1&limit=20",
    "/cliente-contactos?idClte=$IdClte&correo=$Correo&carnetOficial=$Carnet&page=1&limit=20",
    "/posiciones-diarias?idClte=$IdClte&correo=$Correo&carnetOficial=$Carnet&page=1&limit=20",
    "/resumenes-financieros?idClte=$IdClte&correo=$Correo&carnetOficial=$Carnet&page=1&limit=20",
    "/interacciones-financieras?idClte=$IdClte&correo=$Correo&carnetOficial=$Carnet&page=1&limit=20",
    "/cliente-pareto?idClte=$IdClte&correo=$Correo&carnetOficial=$Carnet&page=1&limit=20",
    "/sistema-financiero-banco?idClte=$IdClte&correo=$Correo&carnetOficial=$Carnet&page=1&limit=20"
)

Write-Host "BaseUrl=$BaseUrl carnet=$Carnet correo=$Correo idClte=$IdClte periodo=$Periodo"
Write-Host ("=" * 72)

$results = foreach ($p in $paths) {
    if ($p -eq "/actuator/health/readiness" -or $p -eq "/openapi.yaml") {
        try {
            $resp = Invoke-WebRequest -Uri "$BaseUrl$p" -UseBasicParsing -TimeoutSec 30
            $ok = $resp.StatusCode -ge 200 -and $resp.StatusCode -lt 400
            [pscustomobject]@{ ok = $ok; status = [int]$resp.StatusCode; code = $null; message = $null; count = $null; path = $p; error = $null }
        } catch {
            [pscustomobject]@{ ok = $false; status = $null; code = $null; message = $null; count = $null; path = $p; error = $_.Exception.Message }
        }
    } else {
        Invoke-ApiGet $p
    }
}

$results | Format-Table -AutoSize ok, status, code, count, path
$pass = @($results | Where-Object ok).Count
$fail = @($results | Where-Object { -not $_.ok }).Count
Write-Host ("=" * 72)
Write-Host "PASS=$pass FAIL=$fail TOTAL=$($results.Count)"

if ($fail -gt 0) {
    Write-Host "`nFALLIDOS:"
    $results | Where-Object { -not $_.ok } | ForEach-Object {
        Write-Host ("- [{0}] {1} code={2} msg={3} err={4}" -f $_.status, $_.path, $_.code, $_.message, $_.error)
    }
    exit 1
}
exit 0
