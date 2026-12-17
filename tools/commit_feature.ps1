<#
.SYNOPSIS
    Pipeline de validação e commit local para novas mecânicas do projeto EspadaKIM.

.DESCRIPTION
    1. Verifica se existem alterações pendentes no repositório Git.
    2. Para commits do tipo "feat", valida se docs/features.md foi atualizado.
    3. Executa validação headless na Godot (--headless --quit).
    4. Faz git add e git commit local (sem git push) no padrão Conventional Commits.

.EXAMPLE
    .\tools\commit_feature.ps1 -Message "obstáculos sólidos, plataformas e passagem baixa"

.EXAMPLE
    .\tools\commit_feature.ps1 -Type fix -Message "corrige knockback durante respawn do boneco" -AllowMissingDocs
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Message,

    [ValidateSet("feat", "fix", "refactor", "docs", "chore")]
    [string]$Type = "feat",

    [string]$GodotExe = $env:GODOT_EXE,

    [switch]$SkipValidation,

    [switch]$AllowMissingDocs
)

$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$DefaultGodotExe = "C:\Users\Bruno\OneDrive\Desktop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"

function Resolve-GodotExecutable {
    param([string]$RequestedPath)

    if (-not [string]::IsNullOrWhiteSpace($RequestedPath) -and (Test-Path -LiteralPath $RequestedPath)) {
        return $RequestedPath
    }

    if (Test-Path -LiteralPath $DefaultGodotExe) {
        return $DefaultGodotExe
    }

    $fromPath = Get-Command godot* -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($null -ne $fromPath) {
        return $fromPath.Source
    }

    return $null
}

Push-Location $ProjectRoot
try {
    # 1. Verifica alterações pendentes
    $statusLines = @(git status --porcelain)
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao executar 'git status'. Verifique se este diretório é um repositório Git válido."
    }

    if ($statusLines.Count -eq 0) {
        Write-Host "[Pipeline] Nenhuma alteração pendente para commitar." -ForegroundColor Yellow
        exit 0
    }

    # 2. Para novas funcionalidades, exige atualização de docs/features.md
    if ($Type -eq "feat" -and -not $AllowMissingDocs) {
        $docsChanged = $statusLines | Where-Object { $_ -match "docs/features\.md$" }
        if (-not $docsChanged) {
            throw "[Pipeline] 'docs/features.md' não foi atualizado. Atualize a documentação antes de commitar (ou use -AllowMissingDocs)."
        }
    }

    # 3. Validação na Godot (headless)
    if (-not $SkipValidation) {
        $resolvedGodot = Resolve-GodotExecutable -RequestedPath $GodotExe
        if ([string]::IsNullOrWhiteSpace($resolvedGodot)) {
            throw "[Pipeline] Executável da Godot não encontrado. Defina GODOT_EXE, passe -GodotExe ou use -SkipValidation."
        }

        Write-Host "[Pipeline] Validando projeto na Godot (--headless --quit)..." -ForegroundColor Cyan
        $godotProc = Start-Process -FilePath $resolvedGodot -ArgumentList @("--headless", "--path", "`"$ProjectRoot`"", "--quit") -NoNewWindow -Wait -PassThru
        if ($godotProc.ExitCode -ne 0) {
            throw "[Pipeline] Validação na Godot falhou (exit code $($godotProc.ExitCode)). Commit cancelado."
        }
        Write-Host "[Pipeline] Validação na Godot concluída sem erros." -ForegroundColor Green
    } else {
        Write-Host "[Pipeline] Validação na Godot ignorada (-SkipValidation)." -ForegroundColor Yellow
    }

    # 4. Stage e Commit local (sem push)
    $commitTitle = "${Type}: ${Message}"
    Write-Host "[Pipeline] Preparando commit local: $commitTitle" -ForegroundColor Cyan

    git add -A
    if ($LASTEXITCODE -ne 0) {
        throw "[Pipeline] Falha ao executar 'git add -A'."
    }

    git commit -m $commitTitle
    if ($LASTEXITCODE -ne 0) {
        throw "[Pipeline] Falha ao executar 'git commit'."
    }

    $commitHash = git rev-parse --short HEAD
    Write-Host "[Pipeline] Commit local criado com sucesso ($commitHash). Nenhum git push foi executado." -ForegroundColor Green
}
finally {
    Pop-Location
}
