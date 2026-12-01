$ErrorActionPreference = 'Stop'

$projectId = 'funica-9a16a'
$repositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path

Push-Location $repositoryRoot
try {
    & flutter build web --release
    if ($LASTEXITCODE -ne 0) {
        throw "Flutter web build failed with exit code $LASTEXITCODE."
    }

    & firebase.cmd deploy --only hosting --project $projectId
    if ($LASTEXITCODE -ne 0) {
        throw "Firebase Hosting deploy failed with exit code $LASTEXITCODE."
    }
}
finally {
    Pop-Location
}
