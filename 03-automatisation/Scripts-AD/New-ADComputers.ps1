<#
.SYNOPSIS
    Pre-cree les comptes ordinateurs (postes, portables, serveurs) dans les bonnes OU a partir d'un CSV.

.DESCRIPTION
    Pour chaque ligne du CSV (Nom, OU, Description) :
      - verifie le nom (15 caracteres maximum, lettres, chiffres et tirets)
      - verifie que l'OU existe (colonne OU : chemin sous MDL, ex. Ordinateurs/Siege)
      - cree le compte ordinateur dans cette OU
    Quand une machine du meme nom rejoint ensuite le domaine, elle reprend ce compte et
    reste dans son OU : il n'y a pas besoin de rediriger le conteneur Computers.
    Script idempotent : un compte deja existant est ignore (et signale s'il est dans une autre OU).

.PARAMETER CsvPath
    Chemin du fichier CSV (computers.csv par defaut).

.PARAMETER Delimiter
    Separateur du CSV (virgule par defaut).

.PARAMETER RootOU
    Nom de l'OU racine (MDL par defaut).

.EXAMPLE
    .\New-ADComputers.ps1 -WhatIf

.EXAMPLE
    .\New-ADComputers.ps1 -CsvPath .\computers.csv

.NOTES
    A lancer apres New-OUStructure.ps1, sur un controleur de domaine,
    avec un compte administrateur du domaine.
    Convention de noms : PC-<SITE>-<SERVICE>NN pour un poste fixe, LT-<SITE>-<SERVICE>NN pour un
    portable, SRV-<ROLE>N pour un serveur. SITE : SIE (siege) ou ENT (entrepot).
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$CsvPath = ".\computers.csv",
    [string]$Delimiter = ",",
    [string]$RootOU = "MDL"
)

$ErrorActionPreference = "Stop"
Import-Module ActiveDirectory

$domainDN = (Get-ADDomain).DistinguishedName

if (-not (Test-Path $CsvPath)) { throw "Fichier introuvable : $CsvPath" }
$computers = @(Import-Csv -Path $CsvPath -Delimiter $Delimiter)

$created = 0
$skipped = 0
$errors  = 0
$index   = 0
$ouCache = @{}

foreach ($c in $computers) {
    $index++
    Write-Progress -Activity "Creation des comptes ordinateurs" -Status "$index / $($computers.Count)" -PercentComplete (100 * $index / $computers.Count)

    $name = $c.Nom.Trim().ToUpper()

    # Nom valide : 15 caracteres maximum (limite NetBIOS), lettres, chiffres, tirets
    if ($name -notmatch '^[A-Z0-9-]{1,15}$' -or $name -match '^\d+$') {
        Write-Warning "Nom invalide : '$name' (ligne ignoree)"
        $errors++
        continue
    }

    # DN de l'OU a partir du chemin "Ordinateurs/Siege" -> OU=Siege,OU=Ordinateurs,OU=MDL,DC=...
    $parts = @($c.OU -split '[\\/]' | Where-Object { $_ })
    [array]::Reverse($parts)
    $ouDN = (($parts | ForEach-Object { "OU=$_" }) -join ",") + ",OU=$RootOU,$domainDN"

    if (-not $ouCache.ContainsKey($ouDN)) {
        $ouCache[$ouDN] = [bool](Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$ouDN'" -ErrorAction SilentlyContinue)
    }
    if (-not $ouCache[$ouDN]) {
        Write-Warning "OU introuvable pour $name : $ouDN (ligne ignoree)"
        $errors++
        continue
    }

    $existing = Get-ADComputer -Filter "Name -eq '$name'" -ErrorAction SilentlyContinue
    if ($existing) {
        if ($existing.DistinguishedName -notlike "*,$ouDN") {
            Write-Warning "$name existe deja dans une autre OU : $($existing.DistinguishedName) (non deplace)"
        }
        else {
            Write-Host "Existe deja : $name" -ForegroundColor DarkGray
        }
        $skipped++
    }
    elseif ($PSCmdlet.ShouldProcess($name, "Creer le compte ordinateur dans $ouDN")) {
        try {
            New-ADComputer -Name $name -SamAccountName $name -Path $ouDN `
                -Description $c.Description -Enabled $true
            Write-Host "Cree : $name  ->  $($c.OU)" -ForegroundColor Green
            $created++
        }
        catch {
            Write-Warning "Echec pour $name : $($_.Exception.Message)"
            $errors++
        }
    }
}

Write-Progress -Activity "Creation des comptes ordinateurs" -Completed
Write-Host ""
Write-Host "Termine : $created cree(s), $skipped deja existant(s), $errors erreur(s)." -ForegroundColor Cyan

if (-not $WhatIfPreference) {
    Write-Host ""
    Write-Host "Ordinateurs par OU :" -ForegroundColor Cyan
    Get-ADComputer -Filter * -SearchBase "OU=$RootOU,$domainDN" |
        Group-Object { ($_.DistinguishedName -split ",", 2)[1] -replace ",OU=$RootOU,$domainDN$", "" } |
        Select-Object Name, Count |
        Format-Table -AutoSize
}
