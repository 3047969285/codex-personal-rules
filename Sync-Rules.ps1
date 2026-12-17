#Requires -Version 5.1
[CmdletBinding(DefaultParameterSetName = 'Manual')]
param(
  [Parameter(ParameterSetName = 'Manual')][switch]$SkipPull,
  [Parameter(ParameterSetName = 'Manual')][string]$TestRoot,
  [Parameter(ParameterSetName = 'Check')][switch]$CheckOnly,
  [Parameter(ParameterSetName = 'Install')][switch]$InstallAutoSync,
  [Parameter(ParameterSetName = 'Worker')][switch]$Worker,
  [Parameter(ParameterSetName = 'Once')][switch]$Once,
  [ValidateRange(1, 60)][int]$IntervalMinutes = 5,
  [ValidateRange(0, 3600)][int]$StableSeconds = 60
)

$ErrorActionPreference = 'Stop'
$repoRoot = $PSScriptRoot
$taskName = 'CodexPersonalRulesAutoSync'
$skillNames = @('architecture', 'communication', 'documents', 'java', 'security-execution')
# 仅接管已发布旧版的精确字节，兼容 LF 和 CRLF。退役还必须命中本机安装清单。
$legacyEntry = @('632a87045c84a8c7f43a4613721c41277b71ec30f1507242ed079ab137c61043', '463d8779ba2e29b41d9340a1d11845dba4a640497eef523ddb7bc8f9035b56f2', 'd4f34369bce7f8b95c7ef27837f363beb769a5bd9f430ef2fecf9bdc1f54e60d', '9a1c9a1c18167bad913a95cd2a9cbd7639243e45d57e1c245a27e2efd122d0f9', '054075b6ed8be0beacdc1107858a6caf8406d1dd7710996622955b0ab8922c97', '8d79ab831f4046c3346c33957e194cb32cf6d78ec913620a159f5a1f9bdd4857', '754d8082d495ce46a61866aed75fa9eb7495bd20c70f66ef2569a5b8db4d4c22', '0a3ed40980eef8af246cab2ac1191a84d817cba7deb6240a50b7d8e2610b1ce2')
$retired = @{
  'java-dev-standards.mdc' = @('df25fa65174e25c458e460fcf7d2d315e3735a31eabc951b6e8729e3c91f6875', '733a24e610a3ff42d9069a531d80cf0fc1fc098fc438bcdb2f79c117259f7f92')
  'ruoyi-java-backend.mdc' = @('cd97125f8954a1faef07fbf0b5a3917afb31afa786bacb58def2c10dfd74a6d3', '5cbdc8c7965b55dbfef24bb4defa28560dd4f4ee80db3344e15184ce23c1324a')
}

function Get-RuleHash {
  param([string]$File)
  (Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash
}

function Assert-PlainPath {
  param([string]$Path)
  $cursor = [IO.Path]::GetFullPath($Path)
  while ($cursor) {
    if (Test-Path -LiteralPath $cursor) {
      $item = Get-Item -LiteralPath $cursor -Force
      if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw '拒绝通过链接或目录联接同步，请人工核对。' }
    }
    $cursor = [IO.Path]::GetDirectoryName($cursor)
  }
}

function Get-SafeDestinationPath {
  param([string]$Destination, [string]$RelativePath)
  if (-not $RelativePath -or $RelativePath -match '[:\\\x00-\x1f]|(^|/)(/|$)|[. ](/|$)' -or [IO.Path]::IsPathRooted($RelativePath)) {
    throw '同步清单含非法路径。'
  }
  $target = Join-Path $Destination $RelativePath
  Assert-PlainPath $target
  return $target
}

function Get-RuleFiles {
  param([string]$Source, [string]$Prefix = '')
  Assert-PlainPath $Source
  foreach ($entry in Get-ChildItem -LiteralPath $Source -Force) {
    if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw '规则源中存在链接，请人工核对。' }
    if ($entry.PSIsContainer) {
      Get-RuleFiles $entry.FullName ($Prefix + $entry.Name + '/')
    } else {
      $Prefix + $entry.Name
    }
  }
}

function Get-RuleText {
  param([string]$File, [switch]$Public)
  Assert-PlainPath $File
  $text = [IO.File]::ReadAllText($File, [Text.UTF8Encoding]::new($false, $true))
  if ($Public) { Assert-PublicRule $text }
  $text
}

function Assert-PublicRule {
  param([string]$Text)
  $unsafe = @(
    '-----BEGIN [A-Z ]*PRIVATE KEY-----|\b(?:AKIA|ASIA)[0-9A-Z]{16}\b|gh[pousr]_[A-Za-z0-9]{30,}|github_pat_\w{30,}|sk-[A-Za-z0-9_-]{24,}',
    '(?:password|passwd|pwd|secret|api[_-]?key|access[_-]?key|token|authorization|cookie)\s*["'']?\s*[:=]\s*(?!["'']?\x24\{[A-Za-z_][\w.-]*\}["'']?(?:\s*(?:#.*)?$))\S|bearer\s+\S+',
    '\b(?:\d{1,3}\.){3}\d{1,3}\b|(?<!\d)1[3-9]\d{9}(?!\d)|[\w.+-]+@[\w.-]+\.[a-z]{2,}|(?:[A-Z]:[\\/]Users[\\/]|/(?:home|Users)/)[\w.-]+',
    '(?:jdbc:|[a-z][a-z0-9+.-]*://)\S+|(?:客户名称|工作项目名称|单位名称|内网地址|个人姓名|项目代号|工作内容)\s*[=:：]\s*\S|project-rules-hold[/\\]',
    '[\x00-\x08\x0b\x0c\x0e-\x1f]'
  )
  foreach ($pattern in $unsafe) {
    if ($Text -match ("(?m)" + $pattern)) { throw '保密检查发现待核对内容。未回显原文，请在本地审查。' }
  }
}

function Assert-RuleSet {
  $root = Join-Path $repoRoot 'rules'
  $mirror = Join-Path $repoRoot 'desktop-mirror'
  $sourceFiles = @(Get-RuleFiles $root)
  $mirrorFiles = @(Get-RuleFiles $mirror)
  $names = @($sourceFiles | Where-Object { $_ -match '^[a-z0-9-]+\.mdc$' })
  $required = @('java-12-pipeline.mdc', '00-core-digest.mdc', 'rule-maintenance.mdc', 'windows-automation.mdc',
                'craft-excellence.mdc', 'security-confidentiality.mdc')
  if (@($required | Where-Object { $_ -cnotin $names }).Count) {
    throw '规则源缺少必要分册，已停止安装。'
  }
  $manifest = Get-RuleText (Join-Path $root 'rule-manifest.json') | ConvertFrom-Json
  $copies = @($mirrorFiles | Where-Object { $_ -like '*.mdc' } | ForEach-Object { [IO.Path]::GetFileName($_) })
  $registry = Get-RuleText (Join-Path $mirror 'enforcers.json') | ConvertFrom-Json
  $registered = @($registry.PSObject.Properties | ForEach-Object { $_.Name + '.mdc' })
  if ((Compare-Object $names $copies -CaseSensitive) -or (Compare-Object $names $registered -CaseSensitive) -or
      (Get-RuleHash (Join-Path $root 'rule-manifest.json')) -ne (Get-RuleHash (Join-Path $mirror '00-总纲与清单/rule-manifest.json')) -or
      (Get-RuleHash (Join-Path $root 'USER-RULES-NO-FIGHT-PASTE.txt')) -ne (Get-RuleHash (Join-Path $mirror '05-兼容参考/USER-RULES-NO-FIGHT-PASTE.txt'))) {
    throw '分册、执行方式或清单与镜像不一致。'
  }
  $java = @($manifest.java.required) + @($manifest.java.delivery) + @($manifest.java.byIntent)
  if ((@($manifest.java.required) -join ',') -cne 'java-12-pipeline.mdc' -or
      (@($manifest.java.delivery) -join ',') -cne 'java-09-checklist.mdc' -or
      (Compare-Object @($names | Where-Object { $_ -cmatch '^java-(0[1-9]|1[0-2])-' }) $java -CaseSensitive)) {
    throw 'Java 入口、交付与按需清单不一致。'
  }
  $seen = @{}
  foreach ($id in @($manifest.extensions)) {
    if (-not $id -or $seen.ContainsKey($id) -or ($id + '.mdc') -cnotin $names) { throw '扩展分册缺失或重复。' }
    $seen[$id] = $true
  }
  if (-not $seen['rule-maintenance'] -or -not $seen['windows-automation']) { throw '缺少必要扩展登记。' }
  $entry = (Get-RuleText -Public (Join-Path $repoRoot 'AGENTS.md')).Replace("`r`n", "`n")
  $always = @()
  foreach ($name in $names) {
    $src = Join-Path $root $name
    $text = Get-RuleText -Public $src
    if ($retired.ContainsKey($name) -or $text -notmatch '(?ms)\A---\r?\n.*?^description:\s*\S.*?^---\r?\n\s*\S' -or
        $text -notmatch '(?m)^alwaysApply:[ \t]*(true|false)\s*$') { throw '规则分册格式错误或仍存在旧版总纲。' }
    if ($Matches[1] -eq 'true') {
      $always += $name
      $body = ($text -replace '(?ms)\A---\r?\n.*?^---[ \t]*\r?\n', '').Trim().Replace("`r`n", "`n")
      $start = $entry.IndexOf($body, [StringComparison]::Ordinal)
      if (-not $body -or $start -lt 0 -or $entry.LastIndexOf($body, [StringComparison]::Ordinal) -ne $start) {
        throw "全局入口缺少、重复或改写了常驻分册 $name"
      }
      if ($name -eq 'craft-excellence.mdc' -and $body -notmatch '(?m)^## 代码规范$') { throw '缺少通用代码规范。' }
    }
    $copies = @($mirrorFiles | Where-Object { [IO.Path]::GetFileName($_) -eq $name })
    if ($copies.Count -ne 1 -or (Get-RuleHash $src) -ne (Get-RuleHash (Join-Path $mirror $copies[0]))) {
      throw '规则源与桌面镜像不一致。'
    }
  }
  if (-not $always.Count -or (Compare-Object $always @($manifest.alwaysApply))) { throw '常驻规则清单不一致。' }
  foreach ($name in $skillNames) {
    $skill = Get-RuleText -Public (Join-Path $repoRoot "skills/user-rules-$name/SKILL.md")
    if ($skill -notmatch "(?m)^name: user-rules-$name\s*$" -or $skill -notmatch '(?m)^description: \S') { throw '技能元数据不完整。' }
  }
  if ($entry -notmatch 'java-12-pipeline\.mdc') { throw '全局入口缺少 Java 流程。' }
}

function Sync-ManagedTree {
  param([string]$Source, [string]$Destination, [string]$Name, [string[]]$Only, [switch]$Preview)
  $manifestPath = Get-SafeDestinationPath $manifestRoot ($Name + '.json')
  $previous = @{}
  if (Test-Path -LiteralPath $manifestPath) {
    $old = Get-RuleText $manifestPath | ConvertFrom-Json
    if ($old.source -ne $Name) { throw '安装清单归属不符。' }
    foreach ($item in @($old.items)) {
      if (-not $item.path -or $previous.ContainsKey($item.path) -or $item.sha256 -notmatch '^[0-9a-f]{64}$') {
        throw '安装清单损坏，请人工核对。'
      }
      $previous[$item.path] = $item.sha256
    }
  }
  $relativeFiles = if ($Only) { $Only } else { Get-RuleFiles $Source }
  if (-not $relativeFiles) { throw '拒绝安装空目录。' }
  $items = @()
  foreach ($relative in $relativeFiles) {
    $src = Get-SafeDestinationPath $Source $relative
    $dst = Get-SafeDestinationPath $Destination $relative
    $hash = Get-RuleHash $src
    $current = if (Test-Path -LiteralPath $dst -PathType Leaf) { Get-RuleHash $dst }
    if ($current -and $current -ne $hash -and $current -ne $previous[$relative] -and
        -not ($Name -eq 'agents' -and $legacyEntry -contains $current)) {
      throw "保留未登记或已手改的目标文件，请人工合并后重试。目录组 $Name"
    }
    if ($current -ne $hash) {
      if (Test-Path -LiteralPath $dst -PathType Container) { throw '目标文件与已有目录冲突。' }
      if ($Preview) { continue }
      [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dst))
      [IO.File]::Copy($src, $dst, [bool]$current)
      if ((Get-RuleHash $dst) -ne $hash) { throw '安装结果校验失败。' }
    }
    $items += [pscustomobject]@{ path = $relative; sha256 = $hash }
  }
  foreach ($relative in $previous.Keys) {
    if ($relativeFiles -contains $relative) { continue }
    $leaf = [IO.Path]::GetFileName($relative)
    $target = Get-SafeDestinationPath $Destination $relative
    if (-not (Test-Path -LiteralPath $target -PathType Leaf)) { continue }
    $known = ($Name -eq 'rules' -and $relative -eq $leaf) -or
             ($Name -eq 'desktop-mirror' -and $relative -in @('04-Java规范/java-dev-standards.mdc','05-兼容参考/ruoyi-java-backend.mdc'))
    if ($known -and $retired.ContainsKey($leaf) -and $retired[$leaf] -contains $previous[$relative] -and
        (Get-RuleHash $target) -eq $previous[$relative]) {
      if (-not $Preview) { Remove-Item -LiteralPath $target -ErrorAction Stop }
    } else {
      Write-Warning "保留未识别或已修改的过期文件，请人工核对。目录组 $Name"
      $items += [pscustomobject]@{ path = $relative; sha256 = $previous[$relative] }
    }
  }
  if ($Preview) { return }
  # 即使安装清单相同也要先核验目标文件，避免漏掉手改或缺失。
  if ($previous.Count -eq $items.Count -and
      -not ($items | Where-Object { $previous[$_.path] -cne $_.sha256 } | Select-Object -First 1)) { return }
  [void][IO.Directory]::CreateDirectory($manifestRoot)
  [pscustomobject]@{ source = $Name; items = $items } | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $manifestPath -Encoding UTF8
}

function Install-Rules {
  Assert-RuleSet
  $desktopPath = if ($TestRoot) { Join-Path $profileRoot 'Desktop' } else {
    [Environment]::GetFolderPath([Environment+SpecialFolder]::Desktop)
  }
  if (-not $desktopPath) { throw '找不到当前用户的桌面目录。' }
  foreach ($preview in @($true, $false)) {
    Sync-ManagedTree $repoRoot (Join-Path $profileRoot '.codex') 'agents' -Only @('AGENTS.md') -Preview:$preview
    Sync-ManagedTree (Join-Path $repoRoot 'rules') (Join-Path $profileRoot '.cursor/rules') 'rules' -Preview:$preview
    Sync-ManagedTree (Join-Path $repoRoot 'skills') (Join-Path $profileRoot '.agents/skills') 'skills' -Preview:$preview
    Sync-ManagedTree (Join-Path $repoRoot 'desktop-mirror') (Join-Path $desktopPath '我的规则体系') 'desktop-mirror' -Preview:$preview
  }
}

function Invoke-GitChecked {
  param([string[]]$GitArgs)
  $result = @(& git -C $repoRoot -c core.quotepath=false @GitArgs 2>$null)
  if ($LASTEXITCODE -ne 0) { throw 'Git 操作失败，请检查分支、工作区与网络。' }
  $result
}

function Get-PersonalBranch {
  $login = & gh api --hostname github.com user --jq '.login' 2>$null
  if ($LASTEXITCODE -ne 0 -or $login -notmatch '^[a-z0-9-]+$') { throw '无法确认 GitHub 账号。' }
  $urls = @(Invoke-GitChecked @('remote','get-url','--all','origin'))
  $pushUrls = @(Invoke-GitChecked @('remote','get-url','--push','--all','origin'))
  $pattern = '^(https://github\.com/|git@github\.com:)' + [regex]::Escape($login) + '/codex-personal-rules(?:\.git)?/?$'
  if ($urls.Count -ne 1 -or $pushUrls.Count -ne 1 -or $urls[0] -notmatch $pattern -or $pushUrls[0] -notmatch $pattern) {
    throw '不能确认个人规则仓库的拉取和推送地址。'
  }
  $branch = Invoke-GitChecked @('symbolic-ref','--quiet','--short','HEAD')
  $upstream = Invoke-GitChecked @('rev-parse','--abbrev-ref','--symbolic-full-name','@{upstream}')
  if (-not $branch -or $upstream -cne "origin/$branch") { throw '当前分支没有同名的 GitHub 跟踪分支。' }
  $script:personalLogin = $login
  return $branch
}

function Get-ChangedRules {
  $status = @(Invoke-GitChecked @('status','--porcelain=v1','--untracked-files=all'))
  foreach ($line in $status) {
    if ($line -cnotmatch '^ M (AGENTS\.md|rules/[a-z0-9-]+\.mdc|desktop-mirror/[^/]+/[a-z0-9-]+\.mdc|skills/user-rules-[a-z-]+/SKILL\.md)$') {
      throw '发现非规则、未跟踪、已暂存、新增或删除的改动。请人工核对。'
    }
    $relative = $Matches[1]
    if ($relative.StartsWith('skills/') -and $relative.Split('/')[1].Substring(11) -notin $skillNames) { throw '未登记的技能。' }
    [void](Get-SafeDestinationPath $repoRoot $relative)
    $relative
  }
}

function Get-RuleFingerprint {
  param([string[]]$Files)
  ($Files | Sort-Object | ForEach-Object { Get-RuleHash (Get-SafeDestinationPath $repoRoot $_) }) -join '.'
}

function Assert-PublishedCommit {
  param([string]$Branch, [string]$Commit)
  $ref = "refs/heads/$Branch"
  $rows = @(Invoke-GitChecked @('ls-remote','--exit-code','--refs','origin',$ref))
  if ($Commit -cnotmatch '^[0-9a-f]{40}$' -or $rows.Count -ne 1 -or $rows[0] -cne ($Commit + [char]9 + $ref)) {
    throw '推送后远端提交核对失败。已保留本地提交，停止本轮安装。'
  }
}

function Invoke-SyncCycle {
  $branch = Get-PersonalBranch
  $base = Invoke-GitChecked @('rev-parse','HEAD')
  [void](Invoke-GitChecked @('fetch','--quiet','--no-tags','origin',"refs/heads/$branch"))
  $remote = Invoke-GitChecked @('rev-parse','FETCH_HEAD')
  $files = @(Get-ChangedRules)
  if ($files.Count) {
    if ($base -ne $remote -or -not ($Worker -or $Once)) { throw '存在本机修改或远端分歧，未自动合并或发布。' }
    Assert-RuleSet
    [void](Invoke-GitChecked @('diff','--check','HEAD','--'))
    $fingerprint = Get-RuleFingerprint $files
    $pending = if (Test-Path -LiteralPath $statePath) { Get-RuleText $statePath | ConvertFrom-Json }
    if ($pending.fingerprint -ne $fingerprint -or $pending.base -ne $base -or $pending.branch -cne $branch) {
      [pscustomobject]@{ fingerprint = $fingerprint; base = $base; branch = $branch; since = [DateTime]::UtcNow.Ticks } |
        ConvertTo-Json | Set-Content -LiteralPath $statePath -Encoding UTF8
      return
    }
    if (([DateTime]::UtcNow.Ticks - [long]$pending.since) -lt ([long]$StableSeconds * [TimeSpan]::TicksPerSecond)) { return }
    if ((Get-PersonalBranch) -cne $branch -or (Invoke-GitChecked @('rev-parse','HEAD')) -ne $base) { throw '当前分支已变化。' }
    if ($env:GIT_AUTHOR_NAME -or $env:GIT_AUTHOR_EMAIL -or $env:GIT_COMMITTER_NAME -or $env:GIT_COMMITTER_EMAIL) {
      throw '当前环境覆盖了 Git 提交身份，停止自动提交。'
    }
    $identityArgs = @('-c', "user.name=$personalLogin", '-c', "user.email=$personalLogin@users.noreply.github.com")
    [void](Invoke-GitChecked ($identityArgs + @('commit','--only','--quiet','-m','Sync verified personal rules','--') + $files))
    $commit = Invoke-GitChecked @('rev-parse','HEAD')
    $actual = @(Invoke-GitChecked @('diff','--name-only',$base,$commit,'--'))
    if ((Invoke-GitChecked @('show','-s','--format=%P',$commit)) -ne $base -or (Compare-Object $files $actual) -or
        @(Get-ChangedRules).Count -or (Get-RuleFingerprint $files) -ne $fingerprint -or (Get-PersonalBranch) -cne $branch) {
      throw '提交后核对失败。已保留本机提交，未推送。'
    }
    Assert-RuleSet
    [void](Invoke-GitChecked @('-c','push.followTags=false','push','--quiet','origin',("$commit" + ':refs/heads/' + $branch)))
    Assert-PublishedCommit $branch $commit
  } elseif ($base -ne $remote) {
    [void](Invoke-GitChecked @('merge-base','--is-ancestor',$base,$remote))
    [void](Invoke-GitChecked @('merge','--ff-only','--quiet',$remote))
  }
  Install-Rules
}

function Install-AutomaticSync {
  Invoke-SyncCycle
  $identity = "$env:USERDOMAIN\$env:USERNAME"
  $trigger = New-ScheduledTaskTrigger -AtLogOn -User $identity
  $arguments = '-NoProfile -WindowStyle Hidden -File "{0}" -Worker -IntervalMinutes {1} -StableSeconds {2}' -f $PSCommandPath, $IntervalMinutes, $StableSeconds
  $action = New-ScheduledTaskAction -Execute (Join-Path $PSHOME 'powershell.exe') -Argument $arguments -WorkingDirectory $repoRoot
  $principal = New-ScheduledTaskPrincipal -UserId $identity -LogonType Interactive -RunLevel Limited
  $settings = New-ScheduledTaskSettingsSet -MultipleInstances IgnoreNew -ExecutionTimeLimit ([TimeSpan]::Zero) -StartWhenAvailable
  Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Description 'Sync personal rules for the current user.' | Out-Null
  Start-ScheduledTask -TaskName $taskName
}

if ($CheckOnly) { Assert-RuleSet; Write-Output '本地规则自检通过。'; return }
$profileRoot = $env:USERPROFILE
if ($PSBoundParameters.ContainsKey('TestRoot')) {
  if (-not $SkipPull -or -not $TestRoot -or -not [IO.Path]::IsPathRooted($TestRoot)) {
    throw '隔离安装仅允许 -SkipPull 和独立的绝对目录。'
  }
  $profileRoot = [IO.Path]::GetFullPath($TestRoot)
  if (-not (Test-Path -LiteralPath $profileRoot -PathType Container) -or
      $profileRoot.TrimEnd('\','/') -eq ([string]$env:USERPROFILE).TrimEnd('\','/')) {
    throw '请提供已创建的隔离目录，不能使用真实用户目录。'
  }
  Assert-PlainPath $profileRoot
}
$manifestRoot = Join-Path $profileRoot '.codex/personal-rules-sync'
if ($SkipPull) { Install-Rules; return }
if (-not (Test-Path -LiteralPath (Join-Path $repoRoot '.git'))) { throw '当前目录不是个人规则仓库。' }
$logRoot = Join-Path $env:LOCALAPPDATA 'CodexPersonalRules'
$logPath = Get-SafeDestinationPath $logRoot 'sync.log'
$statePath = Get-SafeDestinationPath $logRoot 'pending-change.json'
[void][IO.Directory]::CreateDirectory($logRoot)
if ($InstallAutoSync) { Install-AutomaticSync; return }
do {
  try {
    Invoke-SyncCycle
  } catch {
    Add-Content -LiteralPath $logPath -Value ([DateTime]::UtcNow.ToString('s') + 'Z 同步中止，请核对登录、分支、规则、自检和安装清单。') -Encoding UTF8
    if (-not $Worker) { throw }
  }
  if ($Worker) { Start-Sleep -Seconds ($IntervalMinutes * 60) }
} while ($Worker)
