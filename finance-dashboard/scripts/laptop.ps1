param(
    [ValidateSet('build', 'start', 'stop', 'logs', 'status', 'export', 'load')]
    [string]$Action = 'start',
    [string]$ImageArchive
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    throw 'Install and start Docker Desktop (Linux containers) first.'
}
function Invoke-Docker {
    & docker @args
    if ($LASTEXITCODE -ne 0) { throw "Docker failed (exit $LASTEXITCODE). See output above." }
}
Invoke-Docker info --format '{{.OSType}}'
Invoke-Docker compose version
if (-not (Test-Path -LiteralPath "$root/.env.laptop")) {
    Copy-Item -LiteralPath "$root/.env.laptop.example" -Destination "$root/.env.laptop"
    Write-Host 'Created .env.laptop from the local example.'
}
$composeArgs = @('compose', '--project-directory', $root, '--env-file', "$root/.env.laptop", '-f', "$root/compose.laptop.yml")
if (-not $ImageArchive) { $ImageArchive = Join-Path $root '../artifacts/finra-laptop-images.tar' }

switch ($Action) {
    'build' { Invoke-Docker @composeArgs build --pull }
    'start' {
        Invoke-Docker @composeArgs up -d --wait --wait-timeout 300
        Invoke-Docker @composeArgs ps
        Write-Host 'Ready. Open the frontend localhost port shown above (default http://localhost:3000).'
    }
    'stop' { Invoke-Docker @composeArgs down }
    'logs' { Invoke-Docker @composeArgs logs --tail 200 -f }
    'status' { Invoke-Docker @composeArgs ps }
    'export' {
        Invoke-Docker @composeArgs build --pull
        Invoke-Docker @composeArgs pull db
        $archiveParent = Split-Path -Parent ([System.IO.Path]::GetFullPath($ImageArchive))
        New-Item -ItemType Directory -Force -Path $archiveParent | Out-Null
        Invoke-Docker image save -o $ImageArchive finra-backend:laptop finra-frontend:laptop postgres:16-alpine
        $archiveHash = Get-FileHash -LiteralPath $ImageArchive -Algorithm SHA256
        $archiveName = Split-Path -Leaf $ImageArchive
        Set-Content -LiteralPath "$ImageArchive.sha256" -Value "$($archiveHash.Hash.ToLowerInvariant())  $archiveName" -Encoding ascii
        $archiveHash
        Write-Host "Exported $ImageArchive"
    }
    'load' {
        if (-not (Test-Path -LiteralPath $ImageArchive -PathType Leaf)) { throw "Archive not found: $ImageArchive" }
        Invoke-Docker image load -i $ImageArchive
    }
}
