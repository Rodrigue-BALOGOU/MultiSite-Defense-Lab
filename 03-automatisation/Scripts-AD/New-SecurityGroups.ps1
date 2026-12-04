<#
.SYNOPSIS
    Cree les groupes de securite par service (groupes globaux GG-...).

.DESCRIPTION
    Cree un groupe global par service dans l'OU MDL\Groupes\GG.
    Script idempotent : un groupe deja existant est ignore.
    Les groupes locaux de domaine (DL-...) seront ajoutes plus tard, avec les partages
    du serveur de fichiers (voir l'exemple en commentaire dans $groups).

.PARAMETER RootOU
    Nom de l'OU racine (MDL par defaut).

.EXAMPLE
    .\New-SecurityGroups.ps1 -WhatIf

.EXAMPLE
    .\New-SecurityGroups.ps1

.NOTES
    A lancer apres New-OUStructure.ps1, sur un controleur de domaine,
    avec un compte administrateur du domaine.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$RootOU = "MDL"
)

$ErrorActionPreference = "Stop"
Import-Module ActiveDirectory

$domainDN = (Get-ADDomain).DistinguishedName

# Sous-OU de MDL\Groupes selon la portee du groupe
$ouByScope = @{ Global = "GG"; DomainLocal = "DL" }

# Un groupe par service : le nom doit correspondre au nom de l'OU du service (GG-<Service>)
$groups = @(
    @{ Name = "GG-Direction-Finance"; Scope = "Global"; Description = "Utilisateurs du service Direction-Finance" }
    @{ Name = "GG-Commercial-Export"; Scope = "Global"; Description = "Utilisateurs du service Commercial-Export" }
    @{ Name = "GG-RH";                Scope = "Global"; Description = "Utilisateurs du service RH" }
    @{ Name = "GG-IT";                Scope = "Global"; Description = "Utilisateurs du service IT" }
    @{ Name = "GG-Logistique";        Scope = "Global"; Description = "Utilisateurs du service Logistique (entrepot)" }
    # Exemple de groupe local de domaine, a ajouter avec le serveur de fichiers :
    # @{ Name = "DL-Partage-Logistique-Modif"; Scope = "DomainLocal"; Description = "Modification du partage Logistique" }
)

$created = 0
$skipped = 0

foreach ($g in $groups) {
    $path = "OU=$($ouByScope[$g.Scope]),OU=Groupes,OU=$RootOU,$domainDN"
    $existing = Get-ADGroup -Filter "Name -eq '$($g.Name)'" -ErrorAction SilentlyContinue

    if ($existing) {
        Write-Host "Existe deja : $($g.Name)" -ForegroundColor DarkGray
        $skipped++
    }
    elseif ($PSCmdlet.ShouldProcess($g.Name, "Creer le groupe ($($g.Scope))")) {
        New-ADGroup -Name $g.Name -SamAccountName $g.Name -GroupScope $g.Scope `
            -GroupCategory Security -Path $path -Description $g.Description
        Write-Host "Cree : $($g.Name)  ->  $path" -ForegroundColor Green
        $created++
    }
}

Write-Host ""
Write-Host "Termine : $created cree(s), $skipped deja existant(s)." -ForegroundColor Cyan

if (-not $WhatIfPreference) {
    Get-ADGroup -Filter * -SearchBase "OU=Groupes,OU=$RootOU,$domainDN" |
        Select-Object Name, GroupScope, GroupCategory |
        Format-Table -AutoSize
}
