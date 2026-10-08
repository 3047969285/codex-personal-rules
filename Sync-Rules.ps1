#Requires -Version 5.1
[CmdletBinding()]
param(
  [switch]$SkipPull
)

$ErrorActionPreference = 'Stop'
$repoRoot = $PSScriptRoot
if (-not $SkipPull) {
  git -C $repoRoot pull --ff-only
  if ($LASTEXITCODE -ne 0) { throw 'git pull failed; resolve repository state before syncing.' }
}

function Copy-ContentTree {
  param(
    [Parameter(Mandatory = $true)][string]$Source,
    [Parameter(Mandatory = $true)][string]$Destination
  )
  if (-not (Test-Path -LiteralPath $Source)) { throw "Source not found: $Source" }
  New-Item -ItemType Directory -Path $Destination -Force | Out-Null
  foreach ($item in Get-ChildItem -LiteralPath $Source -Force) {
    $target = Join-Path $Destination $item.Name
    if ($item.PSIsContainer) {
      Copy-ContentTree -Source $item.FullName -Destination $target
    } else {
      Copy-Item -LiteralPath $item.FullName -Destination $target -Force
    }
  }
}

$profileRoot = $env:USERPROFILE
Copy-Item -LiteralPath (Join-Path $repoRoot 'AGENTS.md') -Destination (Join-Path $profileRoot '.codex\AGENTS.md') -Force
Copy-ContentTree -Source (Join-Path $repoRoot 'rules') -Destination (Join-Path $profileRoot '.cursor\rules')
Copy-ContentTree -Source (Join-Path $repoRoot 'project-rules-hold') -Destination (Join-Path $profileRoot '.cursor\project-rules-hold')
Copy-ContentTree -Source (Join-Path $repoRoot 'skills') -Destination (Join-Path $profileRoot '.agents\skills')
$desktopPath = [Environment]::GetFolderPath([Environment+SpecialFolder]::Desktop)
Copy-ContentTree -Source (Join-Path $repoRoot 'desktop-mirror') -Destination (Join-Path $desktopPath '我的规则体系')
Write-Output 'Personal rules synced from the private repository.'