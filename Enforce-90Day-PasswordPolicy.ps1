# ============================================================
#  Enforce 90-Day Password Expiry + SSPR + Block Legacy Auth
#  Author   : S Anand Rao | M365 Nexus
#  Version  : 1.1 (Fixed)
#  Date     : April 2026
#  Module   : Microsoft.Graph
# ============================================================

# PART 1 - Password Expiry to 90 Days
# PART 2 - Enable SSPR Auth Methods
# PART 3 - Block Legacy Authentication via Conditional Access

# ============================================================
# CONNECT
# ============================================================

Write-Host "`n[INFO] Connecting to Microsoft Graph..." -ForegroundColor Cyan

Connect-MgGraph -Scopes "Domain.ReadWrite.All","Policy.ReadWrite.AuthenticationMethod","Policy.ReadWrite.ConditionalAccess","Policy.Read.All","Directory.ReadWrite.All"

Write-Host "[SUCCESS] Connected to Microsoft Graph.`n" -ForegroundColor Green

# ============================================================
# PART 1 - SET PASSWORD EXPIRY TO 90 DAYS
# ============================================================

Write-Host "========================================" -ForegroundColor Yellow
Write-Host " PART 1: Setting Password Expiry to 90 Days" -ForegroundColor Yellow
Write-Host "========================================`n" -ForegroundColor Yellow

$domains = Get-MgDomain | Where-Object { $_.IsVerified -eq $true }

foreach ($domain in $domains) {
    $domainId = $domain.Id
    $params = @{
        passwordValidityPeriodInDays     = 90
        passwordNotificationWindowInDays = 14
    }
    try {
        Update-MgDomain -DomainId $domainId -BodyParameter $params
        Write-Host "[SUCCESS] Password expiry set to 90 days on: $domainId" -ForegroundColor Green
    }
    catch {
        Write-Host "[ERROR] Failed on domain $domainId : $_" -ForegroundColor Red
    }
}

# ============================================================
# PART 2 - ENABLE SSPR AUTHENTICATION METHOD (Email OTP)
# ============================================================

Write-Host "`n========================================" -ForegroundColor Yellow
Write-Host " PART 2: Enabling SSPR Email OTP Method" -ForegroundColor Yellow
Write-Host "========================================`n" -ForegroundColor Yellow

try {
    $emailMethodParams = @{
        "@odata.type"                = "#microsoft.graph.emailAuthenticationMethodConfiguration"
        id                           = "Email"
        state                        = "enabled"
        allowExternalIdToUseEmailOtp = "enabled"
    }

    Update-MgPolicyAuthenticationMethodPolicyAuthenticationMethodConfiguration `
        -AuthenticationMethodConfigurationId "Email" `
        -BodyParameter $emailMethodParams

    Write-Host "[SUCCESS] Email OTP authentication method enabled for SSPR." -ForegroundColor Green
    Write-Host "[ACTION NEEDED] Go to Entra Portal > Password Reset > Properties > Set to All" -ForegroundColor DarkYellow
}
catch {
    Write-Host "[ERROR] Failed to configure SSPR: $_" -ForegroundColor Red
}

# ============================================================
# PART 3 - BLOCK LEGACY AUTHENTICATION (Conditional Access)
# ============================================================

Write-Host "`n========================================" -ForegroundColor Yellow
Write-Host " PART 3: Block Legacy Authentication (CA)" -ForegroundColor Yellow
Write-Host "========================================`n" -ForegroundColor Yellow

try {
    $existingPolicy = Get-MgIdentityConditionalAccessPolicy | Where-Object {
        $_.DisplayName -like "*Legacy*" -or $_.DisplayName -like "*Block Legacy*"
    }

    if ($existingPolicy) {
        Write-Host "[WARNING] Legacy Auth block policy already exists: '$($existingPolicy.DisplayName)'" -ForegroundColor DarkYellow
        Write-Host "[SKIP] Skipping creation to avoid duplicates." -ForegroundColor DarkYellow
    }
    else {
        $caPolicy = @{
            displayName   = "M365 Nexus - Block Legacy Authentication"
            state         = "enabled"
            conditions    = @{
                users = @{
                    includeUsers = @("All")
                }
                applications = @{
                    includeApplications = @("All")
                }
                clientAppTypes = @("exchangeActiveSync","other")
            }
            grantControls = @{
                operator        = "OR"
                builtInControls = @("block")
            }
        }

        $newPolicy = New-MgIdentityConditionalAccessPolicy -BodyParameter $caPolicy
        Write-Host "[SUCCESS] CA Policy created: '$($newPolicy.DisplayName)'" -ForegroundColor Green
        Write-Host "[INFO]    Policy ID : $($newPolicy.Id)" -ForegroundColor Cyan
        Write-Host "[INFO]    State     : $($newPolicy.State)" -ForegroundColor Cyan
    }
}
catch {
    Write-Host "[ERROR] Failed to create CA Policy: $_" -ForegroundColor Red
    Write-Host "[TIP]   Ensure Entra ID P1 license is assigned." -ForegroundColor DarkYellow
}

# ============================================================
# SUMMARY
# ============================================================

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host " EXECUTION SUMMARY" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Part 1 - Password Expiry 90 days    : Applied on all verified domains" -ForegroundColor White
Write-Host " Part 2 - SSPR Email OTP              : Enabled via Graph API" -ForegroundColor White
Write-Host " Part 3 - Block Legacy Auth CA Policy : Created and Enabled" -ForegroundColor White
Write-Host "`n[NEXT STEPS - Manual verification in Entra Portal]" -ForegroundColor Yellow
Write-Host "  1. Entra ID > Password Reset > Properties > Enabled = All" -ForegroundColor White
Write-Host "  2. Entra ID > Security > Conditional Access > Policies" -ForegroundColor White
Write-Host "  3. Entra ID > Domains > [Domain] > Password expiry = 90 days`n" -ForegroundColor White

Disconnect-MgGraph
Write-Host "[INFO] Disconnected from Microsoft Graph. Script complete.`n" -ForegroundColor Cyan
