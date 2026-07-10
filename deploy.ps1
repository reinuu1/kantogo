# Deploy KantoGO pe GitHub Pages (https://reinuu1.github.io/kantogo/)
# Rulare: .\deploy.ps1  (din D:\Clause\kantogo_app)

$env:PATH = "D:\Clause\flutter\bin;D:\Clause\tools\bin;$env:PATH"

Write-Host "== Teste ==" -ForegroundColor Cyan
flutter test
if ($LASTEXITCODE -ne 0) { Write-Host "Testele au picat - deploy oprit." -ForegroundColor Red; exit 1 }

Write-Host "== Build web ==" -ForegroundColor Cyan
flutter build web --release --no-wasm-dry-run --base-href "/kantogo/"
if ($LASTEXITCODE -ne 0) { Write-Host "Build esuat - deploy oprit." -ForegroundColor Red; exit 1 }

Write-Host "== Publicare pe gh-pages ==" -ForegroundColor Cyan
Set-Location build\web
if (Test-Path .git) { Remove-Item .git -Recurse -Force }
git init -b gh-pages -q
git add -A
git commit -q -m "Deploy KantoGO web $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
git push -f https://github.com/reinuu1/kantogo.git gh-pages
Set-Location ..\..

Write-Host "Publicat: https://reinuu1.github.io/kantogo/ (poate dura ~1 min sa apara)" -ForegroundColor Green
