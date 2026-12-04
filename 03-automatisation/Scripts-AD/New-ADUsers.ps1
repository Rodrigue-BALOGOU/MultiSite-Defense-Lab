<#
.SYNOPSIS
    Cree les utilisateurs a partir d'un fichier CSV et les place dans le groupe de leur service.

.DESCRIPTION
    Pour chaque ligne du CSV (Prenom, Nom, Service, Titre) :
      - cree le compte dans MDL\Utilisateurs\<Service>
      - nom de connexion : premiere lettre du prenom + nom, en minuscules, sans accent
      - active le compte et exige un changement de mot de passe a la premiere connexion
      - ajoute l'utilisateur au groupe GG-<Service>
    Script idempotent : un compte deja existant est ignore.

.PARAMETER CsvPath
    Chemin du fichier CSV (users.csv par defaut).

.PARAMETER Delimiter
    Separateur du CSV (virgule par defaut ; mettre ";" si le fichier vient d'Excel en francais).

.PARAMETER RootOU
    Nom de l'OU racine (MDL par defaut).

.EXAMPLE
    .\New-ADUsers.ps1 -WhatIf

.EXAMPLE
    .\New-ADUsers.ps1 -CsvPath .\users.csv

.NOTES
    A lancer apres New-OUStructure.ps1 et New-SecurityGroups.ps1.
    Le mot de passe initial est demande a l'execution : il n'est ecrit dans aucun fichier.
    Il doit respecter la politique de mots de passe du domaine.
    En production, on utiliserait un mot de passe different par compte, remis de maniere securisee.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$CsvPath = ".\users.csv",
    [string]$Delimiter = ",",
    [string]$RootOU = "MDL"
)

$ErrorActionPreference = "Stop"
Import-Module ActiveDirectory

$domain    = Get-ADDomain
$domainDN  = $domain.DistinguishedName
$upnSuffix = $domain.DNSRoot

function Remove-Diacritics {
    param([string]$Text)
    $normalized = $Text.Normalize([Text.NormalizationForm]::FormD)
    $sb = New-Object System.Text.StringBuilder
    foreach ($c in $normalized.ToCharArray()) {
        if ([Globalization.CharUnicodeInfo]::GetUnicodeCategory($c) -ne [Globalization.UnicodeCategory]::NonSpacingMark) {
            [void]$sb.Append($c)
        }
    }
    return $sb.ToString()
}

if (-not (Test-Path $CsvPath)) { throw "Fichier introuvable : $CsvPath" }
$users = Import-Csv -Path $CsvPath -Delimiter $Delimiter

# Mot de passe initial : demande a l'execution, sauf en simulation
$initialPassword = $null
if (-not $WhatIfPreference) {
    $initialPassword = Read-Host "Mot de passe initial (changement exige a la premiere connexion)" -AsSecureString
}

$created = 0
$skipped = 0
$errors  = 0

foreach ($u in $users) {
    $prenom  = $u.Prenom.Trim()
    $nom     = $u.Nom.Trim()
    $service = $u.Service.Trim()

    $base = (Remove-Diacritics ($prenom.Substring(0, 1) + $nom)).ToLower() -replace "[^a-z0-9]", ""
    $sam  = if ($base.Length -gt 20) { $base.Substring(0, 20) } else { $base }

    $ouDN      = "OU=$service,OU=Utilisateurs,OU=$RootOU,$domainDN"
    $groupName = "GG-$service"

    # Verifications avant creation
    if (-not (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$ouDN'" -ErrorAction SilentlyContinue)) {
        Write-Warning "OU introuvable pour $prenom $nom : $ouDN (ligne ignoree)"
        $errors++
        continue
    }

    $existing = Get-ADUser -Filter "SamAccountName -eq '$sam'" -ErrorAction SilentlyContinue
    if ($existing) {
        Write-Host "Existe deja : $sam" -ForegroundColor DarkGray
        $skipped++
    }
    elseif ($PSCmdlet.ShouldProcess("$sam ($prenom $nom)", "Creer l'utilisateur dans $ouDN")) {
        try {
            New-ADUser -Name "$prenom $nom" -GivenName $prenom -Surname $nom `
                -DisplayName "$prenom $nom" -SamAccountName $sam `
                -UserPrincipalName "$sam@$upnSuffix" -Title $u.Titre -Department $service `
                -Path $ouDN -AccountPassword $initialPassword -Enabled $true `
                -ChangePasswordAtLogon $true
            Write-Host "Cree : $sam  ->  $ouDN" -ForegroundColor Green
            $created++
        }
        catch {
            Write-Warning "Echec pour $sam : $($_.Exception.Message)"
            $errors++
            continue
        }
    }

    # Appartenance au groupe du service
    $group = Get-ADGroup -Filter "Name -eq '$groupName'" -ErrorAction SilentlyContinue
    if (-not $group) {
        Write-Warning "Groupe introuvable : $groupName (lancer d'abord New-SecurityGroups.ps1)"
    }
    elseif (Get-ADUser -Filter "SamAccountName -eq '$sam'" -ErrorAction SilentlyContinue) {
        $isMember = Get-ADGroupMember -Identity $groupName | Where-Object { $_.SamAccountName -eq $sam }
        if (-not $isMember -and $PSCmdlet.ShouldProcess($sam, "Ajouter a $groupName")) {
            Add-ADGroupMember -Identity $groupName -Members $sam
            Write-Host "  + $sam ajoute a $groupName" -ForegroundColor Green
        }
    }
}

Write-Host ""
Write-Host "Termine : $created cree(s), $skipped deja existant(s), $errors erreur(s)." -ForegroundColor Cyan
