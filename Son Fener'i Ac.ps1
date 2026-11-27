# Son Fener projesini MyEngine 2D editöründe açar.
# Editörün "son proje" ayarını bu klasöre çevirir, projeyi güvenilir listesine
# ekler ve editörü başlatır. Editör açıksa önce kapatılması istenir.
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $MyInvocation.MyCommand.Path
$engine  = 'C:\Users\hp\OneDrive - Fatih Sultan Mehmet Vakıf Üniversitesi\Masaüstü\MyEngine2D\build\windows\Release'
$cfg     = Join-Path $env:APPDATA 'MyEngine\MyEngine2D'
$utf8    = New-Object System.Text.UTF8Encoding($false)

$running = Get-Process MyEngine -ErrorAction SilentlyContinue
if ($running) {
    Write-Host 'MyEngine editörü açık; kapatılıyor (kaydedilmemiş değişiklik varsa editör sorar)...'
    $running | ForEach-Object { [void]$_.CloseMainWindow() }
    $running | ForEach-Object { if (-not $_.WaitForExit(20000)) { Write-Host 'Editör kapanmadı; lütfen kapatıp yeniden deneyin.'; exit 1 } }
}

New-Item -ItemType Directory -Force $cfg | Out-Null
function Read-Json($path) {
    if (Test-Path $path) { return [IO.File]::ReadAllText($path, $utf8) | ConvertFrom-Json }
    return $null
}
function Write-Json($path, $obj) { [IO.File]::WriteAllText($path, ($obj | ConvertTo-Json -Depth 10), $utf8) }

# 1) Son açılan proje ve sahne
$statePath = Join-Path $cfg 'editor_state.json'
$state = Read-Json $statePath
if (-not $state) { $state = [pscustomobject]@{} }
$state | Add-Member -Force NoteProperty projectRoot $project
$state | Add-Member -Force NoteProperty scenePath (Join-Path $project 'Level1.json')
Write-Json $statePath $state

# 2) Son projeler listesi
$recentPath = Join-Path $cfg 'recent_projects.json'
$recent = Read-Json $recentPath
$list = @()
if ($recent -and $recent.projects) { $list = @($recent.projects | Where-Object { $_.path -ne $project }) }
$now = [int][double]::Parse((Get-Date -UFormat %s))
$list = @([pscustomobject]@{ lastOpened = $now; name = 'Son Fener'; path = $project }) + $list
Write-Json $recentPath ([pscustomobject]@{ projects = $list })

# 3) Güvenilir projeler (anahtar: küçük harf, eğik çizgi)
$trustPath = Join-Path $cfg 'trusted_projects.json'
$trust = Read-Json $trustPath
$key = ($project -replace '\\', '/')
$key = -join ($key.ToCharArray() | ForEach-Object { if ($_ -ge 'A' -and $_ -le 'Z') { [char]([int]$_ + 32) } else { $_ } })
$keys = @()
if ($trust -and $trust.projects) { $keys = @($trust.projects) }
if ($keys -notcontains $key) { $keys += $key }
Write-Json $trustPath ([pscustomobject]@{ projects = $keys })

Start-Process -FilePath (Join-Path $engine 'MyEngine.exe') -WorkingDirectory $engine
