$Root = Resolve-Path (Join-Path $PSScriptRoot "..\..")
$hits = @()
foreach ($dir in @("apps", "packages\ui")) {
  $path = Join-Path $Root $dir
  if (-not (Test-Path $path)) { continue }
  $hits += Get-ChildItem -Path $path -Recurse -Filter *.dart |
    Select-String -Pattern 'Color\(0x[0-9A-Fa-f]+\)'
}
if ($hits.Count -gt 0) {
  $hits | ForEach-Object { $_.ToString() }
  Write-Error "Raw Color(0x...) found outside packages/design_tokens"
  exit 1
}
Write-Host "OK: no raw hex colors in apps/ or packages/ui"
