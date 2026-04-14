# M365 Nexus Scripts
**By S Anand Rao | M365 Nexus**

Practical Microsoft 365 PowerShell scripts for L1–L3 IT Administrators.

---

## 📂 Scripts

### Enforce-90Day-PasswordPolicy.ps1
Enforces 90-day password expiry compliance in a cloud-only M365 tenant.

**What it does:**
- Sets password expiration policy to 90 days on all verified domains
- Enables SSPR Email OTP authentication method
- Creates Conditional Access policy to block Legacy Authentication

**Requirements:**
- Microsoft.Graph PowerShell module
- Global Administrator role
- Entra ID P1 license (for Conditional Access)

**How to run:**
```powershell
Install-Module Microsoft.Graph -Scope CurrentUser
.\Enforce-90Day-PasswordPolicy.ps1
```

---

📘 Blog: https://anandtechtraining.blogspot.com
