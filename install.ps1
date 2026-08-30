# Instalador do plugin matriz para Windows (PowerShell)
# Uso: irm https://raw.githubusercontent.com/thaleslaray/matriz/master/install.ps1 | iex

$ErrorActionPreference = "Stop"

function Write-Ok   { param($msg) Write-Host "✅ $msg" -ForegroundColor Green }
function Write-Warn { param($msg) Write-Host "⚠️  $msg" -ForegroundColor Yellow }
function Write-Fail { param($msg) Write-Host "❌ $msg" -ForegroundColor Red; exit 1 }
function Write-Info { param($msg) Write-Host "→ $msg" -ForegroundColor Cyan }

Write-Host ""
Write-Host "Plugin matriz — instalador" -ForegroundColor White
Write-Host "──────────────────────────────────────────"
Write-Host ""

# 1. Verificar claude CLI
Write-Info "Verificando Claude Code..."
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
    Write-Fail "Claude Code não encontrado. Instale em https://claude.ai/code e tente novamente."
}
$claudeVersion = (claude --version 2>$null | Select-Object -First 1)
Write-Ok "Claude Code encontrado: $claudeVersion"

# 2. Adicionar marketplace
Write-Info "Adicionando marketplace thaleslaray-matriz..."
try {
    claude plugin marketplace add thaleslaray/matriz 2>$null
    Write-Ok "Marketplace adicionado"
} catch {
    Write-Warn "Marketplace já existia (normal se for reinstalação)"
}

# 3. Instalar plugin
Write-Info "Instalando plugin matriz..."
try {
    claude plugin install "matriz@thaleslaray-matriz" 2>$null
    Write-Ok "Plugin instalado"
} catch {
    Write-Warn "Plugin já instalado — tentando atualizar..."
    try { claude plugin update thaleslaray-matriz 2>$null } catch {}
}

# 4. Criar pastas de workspace
Write-Info "Criando estrutura de workspace..."
$companiesPath = Join-Path $HOME "workspace\companies"
$personalPath  = Join-Path $HOME "workspace\personal"
New-Item -ItemType Directory -Force -Path $companiesPath | Out-Null
New-Item -ItemType Directory -Force -Path $personalPath  | Out-Null
Write-Ok "~/workspace/companies/ e ~/workspace/personal/ prontas"

# 5. Adicionar função 'matriz' ao PowerShell Profile
Write-Info "Adicionando função 'matriz' ao PowerShell Profile..."

$matrizFunction = @'

# ── Plugin matriz — navegador de workspace ──────────────────────────
function _Matriz-Menu {
    param([string]$CompaniesPath, [string]$PersonalPath)
    $entries = @()
    $labels  = @()

    Get-ChildItem -Path $CompaniesPath -Directory -ErrorAction SilentlyContinue | ForEach-Object {
        $entries += $_.FullName
        $labels  += "📊 $($_.Name)"
    }
    Get-ChildItem -Path $PersonalPath -Directory -ErrorAction SilentlyContinue | ForEach-Object {
        $entries += $_.FullName
        $labels  += "🏠 $($_.Name)"
    }

    if ($entries.Count -eq 0) {
        Set-Location (Join-Path $HOME "workspace")
        claude --dangerously-skip-permissions
        return
    }

    Write-Host "Workspace:"
    for ($i = 0; $i -lt $entries.Count; $i++) {
        Write-Host "  $($i+1)) $($labels[$i])"
    }
    $choice = Read-Host "Escolha (1-$($entries.Count))"
    $idx = [int]$choice - 1
    if ($idx -ge 0 -and $idx -lt $entries.Count) {
        Set-Location $entries[$idx]
        claude --dangerously-skip-permissions
    } else {
        Write-Host "Escolha inválida"
    }
}

function matriz {
    param([string]$Mode = "", [string]$Query = "")
    $companies = Join-Path $HOME "workspace\companies"
    $personal  = Join-Path $HOME "workspace\personal"

    switch ($Mode) {
        "" {
            _Matriz-Menu -CompaniesPath $companies -PersonalPath $personal
        }
        "empresa" {
            $base = $companies
        }
        "pessoal" {
            $base = $personal
        }
        default {
            Write-Host "Uso: matriz [empresa|pessoal] [<slug>]"
            return
        }
    }

    if ($Mode -ne "") {
        $dirs = Get-ChildItem -Path $base -Directory -ErrorAction SilentlyContinue
        if ($dirs.Count -eq 0) {
            Write-Host "Nenhuma entrada em $base"
            return
        }
        if ($Query -ne "") {
            $match = $dirs | Where-Object { $_.Name -like "*$Query*" } | Select-Object -First 1
            if ($match) {
                Set-Location $match.FullName
                claude --dangerously-skip-permissions
            } else {
                Write-Host "Slug '$Query' não encontrado em $base"
            }
            return
        }
        if ($dirs.Count -eq 1) {
            Set-Location $dirs[0].FullName
            claude --dangerously-skip-permissions
            return
        }
        Write-Host "Disponíveis em $(Split-Path -Leaf $base):"
        for ($i = 0; $i -lt $dirs.Count; $i++) {
            Write-Host "  $($i+1)) $($dirs[$i].Name)"
        }
        $choice = Read-Host "Escolha (1-$($dirs.Count))"
        $idx = [int]$choice - 1
        if ($idx -ge 0 -and $idx -lt $dirs.Count) {
            Set-Location $dirs[$idx].FullName
            claude --dangerously-skip-permissions
        } else {
            Write-Host "Escolha inválida"
        }
    }
}
# ────────────────────────────────────────────────────────────────────
'@

# Garantir que o diretório do Profile existe
$profileDir = Split-Path -Parent $PROFILE
if (-not (Test-Path $profileDir)) {
    New-Item -ItemType Directory -Force -Path $profileDir | Out-Null
}

# Criar Profile se não existir
if (-not (Test-Path $PROFILE)) {
    New-Item -ItemType File -Force -Path $PROFILE | Out-Null
}

# Remover bloco antigo se existir (entre os marcadores)
$profileContent = Get-Content $PROFILE -Raw -ErrorAction SilentlyContinue
if ($profileContent -match "Plugin matriz") {
    $profileContent = $profileContent -replace '(?s)\r?\n# ── Plugin matriz.*?# ─{66}', ''
    Set-Content $PROFILE $profileContent -NoNewline
    Write-Warn "Removida função 'matriz' antiga do Profile"
}

# Adicionar função atualizada
Add-Content $PROFILE $matrizFunction
Write-Ok "Função 'matriz' adicionada a $PROFILE"

# 6. Resumo final
Write-Host ""
Write-Host "──────────────────────────────────────────"
Write-Host "Instalação concluída!" -ForegroundColor Green
Write-Host ""
Write-Host "Para ativar o comando 'matriz' agora:"
Write-Host ""
Write-Host "  . `$PROFILE"
Write-Host ""
Write-Host "Depois abra um projeto com:"
Write-Host ""
Write-Host "  matriz            → menu de todos os projetos"
Write-Host "  matriz empresa    → listar empresas de IA"
Write-Host "  matriz pessoal    → listar projetos pessoais"
Write-Host ""
Write-Host "Na sessão do Claude, use /matriz:criar-empresa para começar."
Write-Host ""
