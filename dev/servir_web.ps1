# Sert le dossier build/web sur http://localhost:8060/ pour essayer la version web (sans droits admin).
# Arrêt : Ctrl+C. Usage : powershell -ExecutionPolicy Bypass -File dev/servir_web.ps1 [-Port 8060]
param([int]$Port = 8060, [string]$Dossier = "build/web")

$racine = (Resolve-Path (Join-Path $PSScriptRoot "..\$Dossier")).Path
$types = @{
    ".html" = "text/html; charset=utf-8"; ".js" = "text/javascript; charset=utf-8"; ".wasm" = "application/wasm"
    ".png" = "image/png"; ".pck" = "application/octet-stream"; ".json" = "application/json"; ".ico" = "image/x-icon"
}
$ecouteur = New-Object System.Net.HttpListener
$ecouteur.Prefixes.Add("http://localhost:$Port/")
$ecouteur.Start()
Write-Host "Version web : http://localhost:$Port/ (dossier $racine)"
try {
    while ($ecouteur.IsListening) {
        $ctx = $ecouteur.GetContext()
        try {
        $chemin = [Uri]::UnescapeDataString($ctx.Request.Url.AbsolutePath).TrimStart("/")
        if ($chemin -eq "") { $chemin = "index.html" }
        $fichier = [IO.Path]::GetFullPath((Join-Path $racine $chemin))
        if ($fichier.StartsWith($racine) -and (Test-Path -LiteralPath $fichier -PathType Leaf)) {
            $octets = [IO.File]::ReadAllBytes($fichier)
            $ext = [IO.Path]::GetExtension($fichier).ToLower()
            $ctx.Response.ContentType = if ($types.ContainsKey($ext)) { $types[$ext] } else { "application/octet-stream" }
            $ctx.Response.ContentLength64 = $octets.Length
            if ($ctx.Request.HttpMethod -ne "HEAD") { $ctx.Response.OutputStream.Write($octets, 0, $octets.Length) }
        } else {
            $ctx.Response.StatusCode = 404
        }
        } catch {
            Write-Host "Requête abandonnée : $($_.Exception.Message)"
        } finally {
            try { $ctx.Response.Close() } catch {}
        }
    }
} finally {
    $ecouteur.Stop()
}
