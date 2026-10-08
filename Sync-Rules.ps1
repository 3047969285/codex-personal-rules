#Requires -Version 5.1
[CmdletBinding()]
param(
  [switch]$SkipPull,
  [switch]$InstallAutoSync,
  [switch]$Worker,
  [switch]$Once,
  [ValidateRange(1, 60)][int]$IntervalMinutes = 5,
  [ValidateRange(0, 3600)][int]$StableSeconds = 60
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$repoRoot = $PSScriptRoot
$profileRoot = $env:USERPROFILE
$manifestRoot = Join-Path $profileRoot '.codex\personal-rules-sync'
$logRoot = Join-Path $env:LOCALAPPDATA 'CodexPersonalRules'
$logPath = Join-Path $logRoot 'sync.log'
$statePath = Join-Path $logRoot 'pending-change.json'
$taskName = 'CodexPersonalRulesAutoSync'
$expectedRemote = 'https://github.com/3047969285/codex-personal-rules.git'
$managedPaths = @('.gitattributes', 'AGENTS.md', 'README.md', 'Sync-Rules.ps1', 'rules', 'skills', 'desktop-mirror', 'project-rules-hold')
$allowedExtensions = @('.md', '.mdc', '.json', '.txt', '.ps1')

function Get-RelativeFileList {
  param([Parameter(Mandatory = $true)][string]$Source)
  $prefix = [IO.Path]::GetFullPath($Source).TrimEnd([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
  @(Get-ChildItem -LiteralPath $Source -File -Recurse -Force | ForEach-Object { $_.FullName.Substring($prefix.Length).Replace('\', '/') })
}

function Get-SafeDestinationPath {
  param([Parameter(Mandatory = $true)][string]$Destination, [Parameter(Mandatory = $true)][string]$RelativePath)
  if ([IO.Path]::IsPathRooted($RelativePath) -or $RelativePath.Split('/') -contains '..') { throw 'Unsafe path in sync manifest.' }
  $base = [IO.Path]::GetFullPath($Destination).TrimEnd([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)
  $target = [IO.Path]::GetFullPath((Join-Path $base ($RelativePath.Replace('/', [IO.Path]::DirectorySeparatorChar))))
  if (-not $target.StartsWith($base + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) { throw 'Sync manifest path escaped its destination.' }
  return $target
}

function Sync-ManagedTree {
  param([Parameter(Mandatory = $true)][string]$Source, [Parameter(Mandatory = $true)][string]$Destination, [Parameter(Mandatory = $true)][string]$Name)
  if (-not (Test-Path -LiteralPath $Source -PathType Container)) { throw "Source directory not found: $Source" }
  New-Item -ItemType Directory -Path $Destination -Force | Out-Null
  New-Item -ItemType Directory -Path $manifestRoot -Force | Out-Null
  $manifestPath = Join-Path $manifestRoot ($Name + '.json')
  $previous = @{}
  if (Test-Path -LiteralPath $manifestPath) {
    $old = Get-Content -Raw -LiteralPath $manifestPath | ConvertFrom-Json
    foreach ($item in @($old.items)) { $previous[[string]$item.path] = [string]$item.sha256 }
  }
  $relativeFiles = Get-RelativeFileList -Source $Source
  $current = @{}
  foreach ($relative in $relativeFiles) { $current[$relative] = $true }
  foreach ($relative in @($previous.Keys)) {
    if ($current.ContainsKey($relative)) { continue }
    $staleTarget = Get-SafeDestinationPath -Destination $Destination -RelativePath $relative
    if ((Test-Path -LiteralPath $staleTarget -PathType Leaf) -and (Get-FileHash -LiteralPath $staleTarget -Algorithm SHA256).Hash -eq $previous[$relative]) { Remove-Item -LiteralPath $staleTarget -Force }
  }
  $items = @()
  foreach ($relative in $relativeFiles) {
    $sourceFile = Get-SafeDestinationPath -Destination $Source -RelativePath $relative
    $targetFile = Get-SafeDestinationPath -Destination $Destination -RelativePath $relative
    New-Item -ItemType Directory -Path (Split-Path -Parent $targetFile) -Force | Out-Null
    Copy-Item -LiteralPath $sourceFile -Destination $targetFile -Force
    $items += [pscustomobject]@{ path = $relative; sha256 = (Get-FileHash -LiteralPath $targetFile -Algorithm SHA256).Hash }
  }
  [pscustomobject]@{ source = $Name; items = $items } | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $manifestPath -Encoding UTF8
}

function Install-Rules {
  if (-not $SkipPull) {
    & git -C $repoRoot pull --ff-only *> $null
    if ($LASTEXITCODE -ne 0) { throw 'git pull failed; resolve repository state before syncing.' }
  }
  Copy-Item -LiteralPath (Join-Path $repoRoot 'AGENTS.md') -Destination (Join-Path $profileRoot '.codex\AGENTS.md') -Force
  Sync-ManagedTree -Source (Join-Path $repoRoot 'rules') -Destination (Join-Path $profileRoot '.cursor\rules') -Name 'rules'
  Sync-ManagedTree -Source (Join-Path $repoRoot 'project-rules-hold') -Destination (Join-Path $profileRoot '.cursor\project-rules-hold') -Name 'project-rules-hold'
  Sync-ManagedTree -Source (Join-Path $repoRoot 'skills') -Destination (Join-Path $profileRoot '.agents\skills') -Name 'skills'
  $desktopPath = [Environment]::GetFolderPath([Environment+SpecialFolder]::Desktop)
  Sync-ManagedTree -Source (Join-Path $repoRoot 'desktop-mirror') -Destination (Join-Path $desktopPath '我的规则体系') -Name 'desktop-mirror'
}

function Write-SyncLog {
  param([Parameter(Mandatory = $true)][string]$Message)
  New-Item -ItemType Directory -Path $logRoot -Force | Out-Null
  Add-Content -LiteralPath $logPath -Value ("{0} {1}" -f ([DateTime]::UtcNow.ToString('s') + 'Z'), $Message) -Encoding UTF8
}

function Invoke-Git {
  param([Parameter(Mandatory = $true)][string[]]$GitArguments)
  & git -C $repoRoot @GitArguments *> $null
  return ($LASTEXITCODE -eq 0)
}

function Get-SourceStatus {
  $status = @(& git -C $repoRoot status --porcelain=v1 --untracked-files=all -- @managedPaths 2>$null)
  if ($LASTEXITCODE -ne 0) { throw 'Unable to read repository status.' }
  return ($status -join "`n").Trim()
}

function Test-StableChange {
  param([Parameter(Mandatory = $true)][string]$Status)
  if ([string]::IsNullOrWhiteSpace($Status)) { Remove-Item -LiteralPath $statePath -Force -ErrorAction SilentlyContinue; return $false }
  $sha = [Security.Cryptography.SHA256]::Create()
  try { $fingerprint = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($Status))).Replace('-', '') } finally { $sha.Dispose() }
  $now = [DateTime]::UtcNow
  $state = $null
  if (Test-Path -LiteralPath $statePath) { try { $state = Get-Content -Raw -LiteralPath $statePath | ConvertFrom-Json } catch { $state = $null } }
  if ($null -eq $state -or [string]$state.fingerprint -ne $fingerprint) {
    [pscustomobject]@{ fingerprint = $fingerprint; firstSeenUtc = $now.ToString('o') } | ConvertTo-Json | Set-Content -LiteralPath $statePath -Encoding UTF8
    Write-SyncLog 'Local rule changes detected; waiting for a stable interval.'
    return $false
  }
  return (($now - [DateTime]::Parse([string]$state.firstSeenUtc).ToUniversalTime()).TotalSeconds -ge $StableSeconds)
}

function Add-NewManagedFiles {
  foreach ($rootName in @('rules', 'skills', 'desktop-mirror', 'project-rules-hold')) {
    $rootPath = Join-Path $repoRoot $rootName
    if (-not (Test-Path -LiteralPath $rootPath -PathType Container)) { continue }
    foreach ($file in Get-ChildItem -LiteralPath $rootPath -File -Recurse -Force) {
      if ($allowedExtensions -notcontains $file.Extension.ToLowerInvariant()) { continue }
      $relative = $file.FullName.Substring($repoRoot.Length).TrimStart([char[]]@('\', '/'))
      & git -C $repoRoot add -- $relative *> $null
      if ($LASTEXITCODE -ne 0) { throw 'Unable to stage a personal rules file.' }
    }
  }
  foreach ($fileName in @('.gitattributes', 'AGENTS.md', 'README.md', 'Sync-Rules.ps1')) {
    if (Test-Path -LiteralPath (Join-Path $repoRoot $fileName) -PathType Leaf) {
      & git -C $repoRoot add -- $fileName *> $null
      if ($LASTEXITCODE -ne 0) { throw 'Unable to stage a personal rules file.' }
    }
  }
}

function Invoke-SyncCycle {
  if (-not (Test-Path -LiteralPath (Join-Path $repoRoot '.git'))) { throw 'The personal rules clone is missing its Git metadata.' }
  if (-not (Invoke-Git -GitArguments @('fetch', '--quiet', 'origin'))) { throw 'Cloud fetch failed; retrying next cycle.' }
  $status = Get-SourceStatus
  if (-not [string]::IsNullOrWhiteSpace($status)) {
    if (-not (Test-StableChange -Status $status)) { return }
    & git -C $repoRoot add -u -- @managedPaths *> $null
    if ($LASTEXITCODE -ne 0) { throw 'Unable to stage tracked personal rules files.' }
    Add-NewManagedFiles
    & git -C $repoRoot diff --cached --quiet
    $diffCode = $LASTEXITCODE
    if ($diffCode -eq 1) {
      & git -C $repoRoot commit -m 'Auto-sync personal rules' *> $null
      if ($LASTEXITCODE -ne 0) { throw 'Automatic commit failed; check local Git identity.' }
      if (-not (Invoke-Git -GitArguments @('push'))) {
        if (-not (Invoke-Git -GitArguments @('pull', '--rebase', '--autostash'))) {
          & git -C $repoRoot rebase --abort *> $null
          throw 'Cloud update conflicted or push failed; both versions were retained for review.'
        }
        if (-not (Invoke-Git -GitArguments @('push'))) { throw 'Automatic push failed; retrying next cycle.' }
      }
      Write-SyncLog 'Stable local rule changes were committed and pushed to the private cloud repository.'
    } elseif ($diffCode -ne 0) { throw 'Unable to inspect staged changes.' }
    Remove-Item -LiteralPath $statePath -Force -ErrorAction SilentlyContinue
  } else { Remove-Item -LiteralPath $statePath -Force -ErrorAction SilentlyContinue }

  if (-not (Invoke-Git -GitArguments @('push'))) {
    if (-not (Invoke-Git -GitArguments @('pull', '--rebase', '--autostash'))) {
      & git -C $repoRoot rebase --abort *> $null
      throw 'Cloud update conflicted or push failed; retrying next cycle.'
    }
    if (-not (Invoke-Git -GitArguments @('push'))) { throw 'Cloud push failed; retrying next cycle.' }
  }
  if (-not (Invoke-Git -GitArguments @('pull', '--ff-only'))) { throw 'Cloud pull failed; retrying next cycle.' }
  & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -SkipPull *> $null
  if ($LASTEXITCODE -ne 0) { throw 'The cloud version downloaded, but local installation failed.' }
  Write-SyncLog 'Rules and skills are up to date on this computer.'
}

function Install-AutomaticSync {
  $gh = Get-Command gh -ErrorAction SilentlyContinue
  $git = Get-Command git -ErrorAction SilentlyContinue
  if ($null -eq $gh -or $null -eq $git) { throw 'Install Git and GitHub CLI before running this installer.' }
  & gh auth status *> $null
  if ($LASTEXITCODE -ne 0) { throw 'Sign in to the GitHub account that can access the private rules repository, then rerun this installer.' }
  & gh auth setup-git *> $null
  if ($LASTEXITCODE -ne 0) { throw 'GitHub CLI could not configure Git authentication.' }
  & git -C $repoRoot config core.autocrlf false
  & git -C $repoRoot config core.safecrlf false
  if ($LASTEXITCODE -ne 0) { throw 'Could not set repository safe line-ending behavior.' }
  if ($LASTEXITCODE -ne 0) { throw 'Could not set repository line-ending behavior.' }
  $remote = (& git -C $repoRoot remote get-url origin 2>$null | Select-Object -First 1).TrimEnd('/')
  if ($LASTEXITCODE -ne 0 -or $remote -notin @($expectedRemote, $expectedRemote.TrimEnd('.git'))) { throw 'This folder is not the expected private rules repository clone.' }
  & git -C $repoRoot pull --ff-only *> $null
  if ($LASTEXITCODE -ne 0) { throw 'Could not update the private rules repository. Resolve Git state, then rerun the installer.' }
  $login = (& gh api user --jq .login 2>$null | Select-Object -First 1).Trim()
  $accountId = (& gh api user --jq .id 2>$null | Select-Object -First 1).Trim()
  if ([string]::IsNullOrWhiteSpace($login) -or [string]::IsNullOrWhiteSpace($accountId)) { throw 'Could not read the authenticated GitHub identity for automatic commits.' }
  & git -C $repoRoot config user.name $login
  & git -C $repoRoot config user.email ("{0}+{1}@users.noreply.github.com" -f $accountId, $login)
  Install-Rules

  $identity = "$env:USERDOMAIN\$env:USERNAME"
  $trigger = New-ScheduledTaskTrigger -AtLogOn -User $identity
  $powerShellPath = Join-Path $PSHOME 'powershell.exe'
  $arguments = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "{0}" -Worker' -f $PSCommandPath
  $action = New-ScheduledTaskAction -Execute $powerShellPath -Argument $arguments -WorkingDirectory $repoRoot
  $principal = New-ScheduledTaskPrincipal -UserId $identity -LogonType Interactive -RunLevel Limited
  $settings = New-ScheduledTaskSettingsSet -MultipleInstances IgnoreNew -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1) -StartWhenAvailable -DontStopIfGoingOnBatteries
  Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Description 'Automatically publish and install the private Codex personal rules on this computer.' -Force | Out-Null
  Start-ScheduledTask -TaskName $taskName
  Start-Sleep -Seconds 2
  $task = Get-ScheduledTask -TaskName $taskName
  if ($task.State -ne 'Running') { throw "The scheduled task was registered but did not start. Current state: $($task.State)" }
  Write-Output "Automatic personal rules sync is installed and running for $identity."
}

if ($InstallAutoSync) { Install-AutomaticSync; return }
if ($Worker -or $Once) {
  do {
    try { Invoke-SyncCycle } catch { Write-SyncLog ('Sync cycle failed: ' + $_.Exception.Message); if ($Once) { Write-Error $_.Exception.Message; exit 1 } }
    if (-not $Once) { Start-Sleep -Seconds ($IntervalMinutes * 60) }
  } while (-not $Once)
  return
}
Install-Rules
Write-Output 'Personal rules synced from the private repository.'




