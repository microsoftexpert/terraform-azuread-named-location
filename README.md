# 🌐 Azure AD **Named Location** Terraform Module

> **Creates a single Microsoft Entra ID named location — either an IP-range location or a country/region location — for use as an include/exclude condition in Conditional Access policies.** Typed `ip` / `country` schemas, exactly-one-of enforcement, CIDR validation, and `object_id` surfaced for CA wiring. Built for azuread **v3.x**.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12-7B42BC) ![azuread](https://img.shields.io/badge/azuread-3.x-0078D4) ![module](https://img.shields.io/badge/module-v1.0.0-1F6FEB) ![type](https://img.shields.io/badge/type-standalone-2E7D32) ![resources](https://img.shields.io/badge/resources-1-2E7D32)

---

## 🧩 Overview

This module manages one **`azuread_named_location`** resource. A named location is a reusable, tenant-scoped label for a set of public IP ranges **or** a set of countries/regions, referenced by `object_id` from Conditional Access policy location conditions.

- 🗺️ Creates **one** named location of **exactly one** type — `ip` **or** `country`, never both.
- 🔢 **IP location** — public IPv4/IPv6 CIDR ranges, optionally marked **trusted**.
- 🌍 **Country location** — ISO 3166-2 two-letter codes, with a configurable lookup method (`clientIpAddress` or `authenticatorAppGps`) and optional inclusion of unknown regions.
- ✅ **Type-as-contract** — deeply-typed `object` inputs, baked-in safe defaults (`trusted = false`, `include_unknown_countries_and_regions = false`), and `validation {}` blocks that reject a malformed call at plan time.
- 🔑 Emits **`object_id`** — the universal key consumed by `terraform-azuread-conditional-access-policy` location conditions.
- ✅ Built and validated against **`hashicorp/azuread` `>= 2.0, < 4.0`** (verified against **v3.9.0**).

> 💡 **Why it matters:** Named locations are the single source of truth for "where" in your Conditional Access posture. Defining them as code makes trusted-network and geo-blocking decisions reviewable, versioned, and auditable instead of hand-edited in the portal.

---

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules actively maintained and continually improving. Thank you for being part of the community!

---

## 🗺️ Where this fits in the family

This module is a leaf policy-building-block module — it takes no inputs from other `terraform-azuread-*` modules, defining an IP-range or country/region location from static configuration. Per SCOPE.md, its only downstream consumer is `terraform-azuread-conditional-access-policy`, which references this module's `object_id` in a `conditions.locations` include/exclude list.

```mermaid
flowchart LR
 THIS["terraform-azuread-named-location<br/>(THIS MODULE)"]
 CAP["terraform-azuread-conditional-access-policy"]

 THIS -->|"object_id"| CAP

 style THIS fill:#8957E5,color:#fff
```

This module **consumes** no other module's outputs — its `ip`/`country` blocks are static configuration; it **emits** `object_id`, consumed by `terraform-azuread-conditional-access-policy`'s `conditions.locations.included_locations` / `excluded_locations` — see the Emits table in [SCOPE.md](./SCOPE.md).

---

## 🧬 What this module builds

A single resource with two mutually-exclusive dynamic blocks — exactly one of `ip` or `country` is rendered per instance, enforced by an XOR `validation {}` block on the inputs.

```mermaid
flowchart TD
 subgraph mod["terraform-azuread-named-location"]
 THIS["azuread_named_location.this<br/>(keystone)<br/>display_name"]
 IP["dynamic ip<br/>(when var.ip != null)<br/>ip_ranges, trusted"]
 COUNTRY["dynamic country<br/>(when var.country != null)<br/>countries_and_regions"]
 end

 THIS --> IP
 THIS --> COUNTRY

 style THIS fill:#8957E5,color:#fff
```

---

## 📁 Module Structure

```
terraform-azuread-named-location/
├── providers.tf # azuread >= 2.0, < 4.0; terraform >= 1.12.0; no provider{} block
├── variables.tf # display_name, ip, country, timeouts
├── main.tf # azuread_named_location.this with dynamic ip/country/timeouts
├── outputs.tf # object_id (primary), id, display_name, location_type, ip_ranges, trusted, countries_and_regions
├── SCOPE.md # cross-module contract + Graph API permissions
└── README.md
```

---

## ⚙️ Quick Start

```hcl
module "trusted_hq" {
  source = "git::https://github.com/microsoftexpert/terraform-azuread-named-location?ref=v1.0.0"

  display_name = "Corporate HQ - Trusted"
  ip = {
    ip_ranges = ["198.51.100.0/24", "203.0.113.0/24"]
    trusted   = true
  }
}
```

---

## 🔑 Graph API Permissions Required

The Terraform service principal must hold these **application** roles (with admin consent granted) before `apply` will succeed.

| Permission | Type | Required for |
|---|---|---|
| `Policy.ReadWrite.ConditionalAccess` | Application | Creating, updating, and deleting named locations |
| `Policy.Read.All` | Application | Reading named locations during plan/refresh |

> ⚠️ Both roles require **admin consent**. If you authenticate as a **user** instead of a service principal, the principal needs the **Conditional Access Administrator** or **Global Administrator** directory role. A missing permission surfaces as a `403 Authorization_RequestDenied` during plan or apply — not at HCL validation time.

---

## 🔌 Typical wiring

Derived from the module's `outputs.tf` and the SCOPE.md Emits table. Primary output is **`object_id`**.

| This module output | Feeds into |
|---|---|
| `object_id` | `terraform-azuread-conditional-access-policy` → `conditions.locations.included_locations` / `excluded_locations` |
| `object_id` | Any Conditional Access automation keyed on named-location object IDs |
| `location_type` | Caller logic that branches on `"ip"` vs `"country"` (e.g. CAE-eligibility checks) |
| `display_name` | Audit logging, drift reports, policy documentation |

```hcl
module "trusted_hq" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-named-location?ref=v1.0.0"
  display_name = "Corporate HQ - Trusted"
  ip           = { ip_ranges = ["198.51.100.0/24"], trusted = true }
}

module "block_sanctioned" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-named-location?ref=v1.0.0"
  display_name = "High-Risk Countries"
  country      = { countries_and_regions = ["KP", "IR"] }
}

module "ca_geo_block" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-conditional-access-policy?ref=v1.0.0"
  display_name = "Block sign-in from high-risk countries"
  #...
  conditions = {
    #...
    locations = {
      included_locations = [module.block_sanctioned.object_id]
      excluded_locations = [module.trusted_hq.object_id]
    }
  }
}
```

---

## 🧠 Architecture Notes

- **Exactly one of `ip` / `country`.** Both variables default to `null`; a `validation {}` block enforces XOR (`(var.ip != null) != (var.country != null)`). Supply one block per module instance — model multiple locations as multiple module calls. This cross-variable `validation {}` relies on Terraform **≥ 1.9** referencing other variables in validation conditions — covered by this module's `>= 1.12.0` floor.
- **Switching type is destructive. # IMMUTABLE (type).** Changing a location from `ip` to `country` (or vice versa) forces destroy/recreate — and the new object gets a new `object_id`, so every CA policy referencing it must be re-wired. `display_name` and the contents of a block (ranges, codes, `trusted`) update in place.
- **CIDR rules are server-enforced.** The provider/Graph requires every IP range in CIDR notation with a prefix of **`/8` or larger** (MS Learn: masks greater than `/8`). The module validates *CIDR shape* via `can(cidrhost(...))` at plan time, but the `/8` floor and public-address requirement are enforced by Graph — a bad prefix returns an API error on apply, not at validation.
- **Trusted is IP-only and consequential.** `trusted = true` feeds Entra ID Protection risk scoring and CAE. A trusted location **cannot be deleted** until its trusted designation is removed first — expect a two-step apply when destroying a trusted location.
- **CAE sees IP locations only.** Continuous Access Evaluation enforces location changes in near-real-time **only** for IP-based named locations. Country/region locations and `authenticatorAppGps` lookups fall back to a one-hour token. For strict, real-time enforcement, define IP locations covering **all** egress IPs (IPv4 **and** IPv6).
- **GPS lookup needs Authenticator.** `country_lookup_method = "authenticatorAppGps"` relies on the Microsoft Authenticator app reporting GPS and prompts users to share location; it is unsuitable for unattended/headless workloads. Default `clientIpAddress` is the safe choice.
- **Graph permissions are an apply-time prerequisite**, not an HCL concern — see the table above. Document them in the SP before first apply.

---

## 📚 Example Library (copy-paste)

<details>
<summary><b>1 · Minimal — IP location</b></summary>

```hcl
module "office" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-named-location?ref=v1.0.0"
  display_name = "Branch Office"
  ip = {
    ip_ranges = ["198.51.100.0/24"]
  }
}
```
`trusted` defaults to `false`.
</details>

<details>
<summary><b>2 · Minimal — country location</b></summary>

```hcl
module "us_only" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-named-location?ref=v1.0.0"
  display_name = "United States"
  country = {
    countries_and_regions = ["US"]
  }
}
```
`country_lookup_method` defaults to `clientIpAddress`; `include_unknown_countries_and_regions` defaults to `false`.
</details>

<details>
<summary><b>3 · Trusted corporate network</b></summary>

```hcl
module "corp_trusted" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-named-location?ref=v1.0.0"
  display_name = "Corporate HQ - Trusted"
  ip = {
    ip_ranges = ["198.51.100.0/24", "203.0.113.0/24"]
    trusted   = true
  }
}
```
Trusted locations improve risk scoring and CAE accuracy. Remember: a trusted location can't be deleted until `trusted` is set back to `false` first.
</details>

<details>
<summary><b>4 · IPv6 ranges</b></summary>

```hcl
module "ipv6_egress" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-named-location?ref=v1.0.0"
  display_name = "Corporate IPv6 Egress - Trusted"
  ip = {
    ip_ranges = ["2001:db8:abcd:0012::/64", "2001:db8::1/128"]
    trusted   = true
  }
}
```
For real-time CAE enforcement, include **both** IPv4 and IPv6 egress ranges.
</details>

<details>
<summary><b>5 · Mixed IPv4 + IPv6 in one location</b></summary>

```hcl
module "all_egress" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-named-location?ref=v1.0.0"
  display_name = "All Corporate Egress - Trusted"
  ip = {
    ip_ranges = ["198.51.100.0/24", "203.0.113.0/24", "2001:db8:abcd::/48"]
    trusted   = true
  }
}
```
</details>

<details>
<summary><b>6 · Country block list</b></summary>

```hcl
module "high_risk" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-named-location?ref=v1.0.0"
  display_name = "High-Risk Countries"
  country = {
    countries_and_regions                 = ["KP", "IR", "SY", "CU"]
    include_unknown_countries_and_regions = true
  }
}
```
Setting `include_unknown_countries_and_regions = true` captures IPs that don't map to any country — pair with a *block* CA policy so unknown origins are denied.
</details>

<details>
<summary><b>7 · GPS-based country location</b></summary>

```hcl
module "gps_switzerland" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-named-location?ref=v1.0.0"
  display_name = "GPS - Switzerland"
  country = {
    countries_and_regions = ["CH"]
    country_lookup_method = "authenticatorAppGps"
  }
}
```
> ⚠️ GPS lookup requires the Microsoft Authenticator app and prompts users for location. Use only for high-sensitivity, interactive scenarios — never for service accounts.
</details>

<details>
<summary><b>8 · Allow-list of approved countries</b></summary>

```hcl
module "approved_countries" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-named-location?ref=v1.0.0"
  display_name = "Approved Operating Countries"
  country = {
    countries_and_regions = ["US", "CA", "GB"]
  }
}
```
Reference as `included_locations` in an *allow* policy, or as `excluded_locations` in a *block-everywhere-else* policy.
</details>

<details>
<summary><b>9 · Custom operation timeouts</b></summary>

```hcl
module "slow_tenant" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-named-location?ref=v1.0.0"
  display_name = "VPN Egress"
  ip           = { ip_ranges = ["203.0.113.0/24"] }

  timeouts = {
    create = "10m"
    delete = "10m"
  }
}
```
The resource is rate-limited to **1 request/second** by Graph — extend timeouts for large batches.
</details>

<details>
<summary><b>10 · Production-ready — trusted network set</b></summary>

```hcl
locals {
  casey_egress_ipv4 = ["198.51.100.0/24", "203.0.113.0/24"]
  casey_egress_ipv6 = ["2001:db8:casey::/48"]
}

module "casey_trusted_network" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-named-location?ref=v1.0.0"
  display_name = "Trusted Corporate Network"
  ip = {
    ip_ranges = concat(local.casey_egress_ipv4, local.casey_egress_ipv6)
    trusted   = true
  }
}
```
</details>

<details>
<summary><b>11 · Hardened — geo allow-list + trusted-egress, both as code</b></summary>

```hcl
module "trusted_egress" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-named-location?ref=v1.0.0"
  display_name = "Trusted Egress - All"
  ip = {
    ip_ranges = ["198.51.100.0/24", "2001:db8:casey::/48"]
    trusted   = true
  }
}

module "approved_geo" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-named-location?ref=v1.0.0"
  display_name = "Approved Countries"
  country = {
    countries_and_regions                 = ["US", "CA"]
    include_unknown_countries_and_regions = true
  }
}
```
Two locations, two module calls — the hardened posture is "trusted egress is the only trusted location, and everything outside approved countries (including unknown) is in scope to block."
</details>

<details>
<summary><b>12 · Cross-module wiring — feed a Conditional Access policy</b></summary>

```hcl
module "block_locations" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-named-location?ref=v1.0.0"
  display_name = "High-Risk Countries"
  country      = { countries_and_regions = ["KP", "IR"] }
}

module "trusted_locations" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-named-location?ref=v1.0.0"
  display_name = "Corporate HQ - Trusted"
  ip           = { ip_ranges = ["198.51.100.0/24"], trusted = true }
}

module "ca_block_high_risk" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-conditional-access-policy?ref=v1.0.0"
  display_name = "Block sign-in from high-risk countries"
  state        = "enabledForReportingButNotEnforced" # report-only first

  conditions = {
    client_app_types = ["all"]
    applications     = { included_applications = ["All"] }
    users            = { included_users = ["All"] }
    locations = {
      included_locations = [module.block_locations.object_id]
      excluded_locations = [module.trusted_locations.object_id]
    }
  }

  grant_controls = {
    operator          = "OR"
    built_in_controls = ["block"]
  }
}
```
> ℹ️ Always start the consuming CA policy in **report-only** (`enabledForReportingButNotEnforced`) and promote to `enabled` only after reviewing sign-in logs.
</details>

<details>
<summary><b>13 · Fan-out — many named locations from one map</b></summary>

```hcl
variable "branch_offices" {
  type = map(object({
    display_name = string
    ip_ranges    = list(string)
    trusted      = optional(bool, false)
  }))
}

module "branch_locations" {
  source   = "git::https://github.com/microsoftexpert/terraform-azuread-named-location?ref=v1.0.0"
  for_each = var.branch_offices

  display_name = each.value.display_name
  ip = {
    ip_ranges = each.value.ip_ranges
    trusted   = each.value.trusted
  }
}

# Collect every object_id for a CA policy:
# values(module.branch_locations)[*].object_id
```
> ⚠️ A tenant allows at most **195** named locations and **2000** IP ranges per location — size your map accordingly.
</details>

---

## 📦 Inputs (high-level)

**Identity**
- `display_name` *(string, required)* — unique friendly name; **updatable in place**, not a replacement trigger. Empty/whitespace rejected by validation.

**Location type — supply exactly one**
- `ip` *(object, default `null`)* — IP-based location:
 ```hcl
 object({
 ip_ranges = list(string) # IPv4/IPv6 CIDR; prefix /8 or larger; non-empty
 trusted = optional(bool, false) # mark as trusted
 })
 ```
 Validated: XOR with `country`, non-empty `ip_ranges`, every entry valid CIDR (`can(cidrhost(...))`).
- `country` *(object, default `null`)* — country/region-based location:
 ```hcl
 object({
 countries_and_regions = list(string) # two-letter ISO 3166-2; non-empty
 country_lookup_method = optional(string, "clientIpAddress") # or "authenticatorAppGps"
 include_unknown_countries_and_regions = optional(bool, false)
 })
 ```
 Validated: non-empty `countries_and_regions`, each code length 2, `country_lookup_method` enum.

**Tail**
- `timeouts` *(object, default `{}`)* — `create` / `read` / `update` / `delete` operation timeouts.

> ℹ️ No `tags` variable — `azuread_named_location` does not support tags. No `resource_group_name` — azuread resources are tenant-scoped.

---

## 🧾 Outputs

**Primary**
- `object_id` *(string)* — Object ID of the named location. **Primary output** — consumed by CA policy location conditions.
- `id` *(string)* — Fully-qualified Graph ID (`/identity/conditionalAccess/namedLocations/<object_id>`).

**Identity**
- `display_name` *(string)* — The named location's display name.
- `location_type` *(string)* — `"ip"` or `"country"`, derived from which input was set.

**Type-conditional (`null` for the other location type)**
- `ip_ranges` *(list(string))* — Configured IP CIDR ranges. `null` for country-based locations (`try(one(...), null)`).
- `trusted` *(bool)* — Whether the IP location is trusted. `null` for country-based locations.
- `countries_and_regions` *(list(string))* — Configured ISO 3166-2 codes. `null` for IP-based locations.

> ℹ️ This resource exposes **no credentials**, so there are **no `sensitive` or write-only outputs**. The type-conditional outputs (`ip_ranges`, `trusted`, `countries_and_regions`) are `null` when the other location type was created — guarded with `try(one(...), null)`.

---

## 🧱 Design Principles

- **Type-as-contract** — `ip` and `country` mirror the provider blocks exactly; a malformed nested key is a plan-time type error.
- **Exactly-one-of, enforced** — XOR validation makes "neither" and "both" impossible to apply.
- **Secure defaults** — `trusted = false`, `include_unknown_countries_and_regions = false`, `country_lookup_method = "clientIpAddress"`. The risky choice always costs extra keystrokes.
- **Total renderer** — `main.tf` is pure projection: `dynamic` blocks keyed on `!= null`, `try(x, default)` on every optional nested field.
- **Composable** — no `provider {}` block, no hidden data-source reads; outputs expose exactly what a CA policy needs.
- **One location per call** — multiple named locations = multiple module instances (or `for_each`), keeping each resource independently planned and destroyed.

---

## 🚀 Runbook

```powershell
cd C:\GitHubCode\newazureadmodules\terraform-azuread-named-location
terraform init -backend=false
terraform validate
terraform fmt -check
```

> ℹ️ No `plan`/`apply` in this runbook — azuread modules require live tenant credentials (tenant ID + service principal with the Graph roles above). The offline gate confirms structural correctness. Test `plan`/`apply` only against a **non-production** tenant.

---

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `403 Authorization_RequestDenied` on plan/apply | SP missing `Policy.ReadWrite.ConditionalAccess` / `Policy.Read.All`, or admin consent not granted | Grant both **application** roles and admin-consent them; re-run after a few minutes for consent to replicate. |
| `Exactly one of ip or country must be specified` | Both `ip` and `country` set, or neither | Supply exactly one block. For multiple locations, call the module multiple times. |
| Plan shows **destroy + create** after a small edit | You switched `ip` ↔ `country`. **# IMMUTABLE (type)** | Expected — the location is recreated with a **new `object_id`**; re-wire every CA policy that referenced the old ID. |
| `400` / invalid CIDR on apply (passed validation) | Prefix smaller than `/8`, a private/non-public IP, or malformed IPv6 | Use public ranges with prefix **`/8` or larger**; the module validates CIDR *shape* but Graph enforces the `/8` floor and public-address rule server-side. |
| Cannot delete a named location | The location is marked **trusted** | Set `ip.trusted = false` and apply, then destroy — trusted locations can't be deleted while trusted. |
| Deleted location still appears / restorable | Named locations have a **30-day soft-delete** window | Expected; restore from the portal within 30 days, or wait for purge. |
| Throttling / slow applies with many locations | Resource is limited to **1 request/second** by Graph | Reduce `-parallelism`, extend `timeouts`, and stay within **195 locations** / **2000 ranges per location**. |
| CA location policy not enforced in real time | Country/region or `authenticatorAppGps` location — **CAE only sees IP locations** | For real-time CAE enforcement, define **IP** locations covering all IPv4 **and** IPv6 egress. |
| Country code mismatch (e.g. `US` vs `PR`) | Device-platform GPS APIs report region codes differently | Include both codes, or prefer `clientIpAddress` lookup for consistency. |

---

## 🔗 Related Docs

- [azuread_named_location resource](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/resources/named_location)
- [Conditional Access: Network assignment (named locations)](https://learn.microsoft.com/entra/identity/conditional-access/concept-assignment-network)
- [Block access by location](https://learn.microsoft.com/entra/identity/conditional-access/policy-block-by-location)
- [IPv6 support in Microsoft Entra ID](https://learn.microsoft.com/troubleshoot/entra/entra-id/ad-dmn-services/azure-ad-ipv6-support)
- [Continuous Access Evaluation — location limitations](https://learn.microsoft.com/entra/identity/conditional-access/concept-continuous-access-evaluation#limitations)
- `terraform-azuread-conditional-access-policy` — the primary consumer of `object_id`

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
