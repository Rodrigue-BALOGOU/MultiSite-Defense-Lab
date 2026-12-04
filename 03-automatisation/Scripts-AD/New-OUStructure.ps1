<#
.SYNOPSIS
    Cree la structure d'OU du domaine (script idempotent : on peut le relancer sans risque).

.DESCRIPTION
    Cree une OU racine (MDL par defaut), puis ses sous-OU : Utilisateurs, Ordinateurs,
    Groupes et Serveurs, avec leurs sous-dossiers.
    Les OU deja existantes sont ignorees. Chaque OU creee est protegee contre la
    suppression accidentelle.

.PARAMETER RootOU
    Nom de l'OU racine (MDL par defaut).

.EXAMPLE
    .\New-OUStructure.ps1 -WhatIf
    Affiche ce qui serait cree, sans rien modifier.

.EXAMPLE
    .\New-OUStructure.ps1
    Cree la structure.

.NOTES
    A lancer sur un controleur de domaine, avec un compte administrateur du domaine.
    Pour modifier la structure, il suffit de changer le tableau $structure ci-dessous.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$RootOU = "MDL"
)

$ErrorActionPreference = "Stop"
Import-Module ActiveDirectory

$domainDN = (Get-ADDomain).DistinguishedName

# Structure voulue : OU parent -> liste des sous-OU
# Pour regrouper Commercial et RH, remplacer les deux noms par "Commercial-RH".
$structure = [ordered]@{
    "Utilisateurs" = @("Direction-Finance", "Commercial-Export", "RH", "IT", "Logistique")
    "Ordinateurs"  = @("Siege", "Entrepot")
    "Groupes"      = @("DL", "GG")
    "Serveurs"     = @("Fichiers", "Sauvegarde", "Supervision", "Web")
}

function New-OUIfMissing {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][string]$ParentDN
    )

    $dn = "OU=$Name,$ParentDN"
    $existing = Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$dn'" -ErrorAction SilentlyContinue

    if ($existing) {
        Write-Host "Existe deja : $dn" -ForegroundColor DarkGray
    }
    elseif ($PSCmdlet.ShouldProcess($dn, "Creer l'OU")) {
        New-ADOrganizationalUnit -Name $Name -Path $ParentDN -ProtectedFromAccidentalDeletion $true
        Write-Host "Creee : $dn" -ForegroundColor Green
    }
    return $dn
}

# OU racine, puis les branches et leurs sous-dossiers
$rootDN = New-OUIfMissing -Name $RootOU -ParentDN $domainDN

foreach ($parent in $structure.Keys) {
    $parentDN = New-OUIfMissing -Name $parent -ParentDN $rootDN
    foreach ($child in $structure[$parent]) {
        $null = New-OUIfMissing -Name $child -ParentDN $parentDN
    }
}

# Verification (uniquement si on a vraiment cree quelque chose)
if (-not $WhatIfPreference) {
    Write-Host ""
    Write-Host "Structure obtenue :" -ForegroundColor Cyan
    Get-ADOrganizationalUnit -Filter * -SearchBase "OU=$RootOU,$domainDN" |
        Sort-Object DistinguishedName |
        Select-Object Name, DistinguishedName |
        Format-Table -AutoSize
}
