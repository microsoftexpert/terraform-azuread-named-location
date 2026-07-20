# SCOPE — terraform-azuread-named-location

Single-resource module. Manages one Microsoft Entra ID named location (an IP-range
location **or** a country/region location) for use in Conditional Access policies.

## In scope
- `azuread_named_location.this` — rendered with mutually-exclusive `dynamic "ip"` / `dynamic "country"` blocks (exactly one per instance)

## Out of scope (consumed by ID, owned elsewhere)
- `azuread_conditional_access_policy` — consumes this module's `object_id` in its `locations` condition (owned by `terraform-azuread-conditional-access-policy`)

## Data sources used
- None. (`data.azuread_named_location` exists in the provider for read-only lookup of an
  existing named location by `display_name`, but is **not** used by this creation module.)

## Graph API permissions required
| Permission | Type | Required for |
|---|---|---|
| `Policy.ReadWrite.ConditionalAccess` | Application | Creating, updating, and deleting named locations |
| `Policy.Read.All` | Application | Reading named locations during plan/refresh |

Both application roles require **admin consent**. When authenticating as a user principal
instead of a service principal, the **Conditional Access Administrator** or
**Global Administrator** directory role is required. A missing permission surfaces as
`403 Authorization_RequestDenied` at plan/apply time, never at HCL validation.

## Emits
| Output | Description | Typically consumed by |
|---|---|---|
| `object_id` | Object ID of the named location | `terraform-azuread-conditional-access-policy` (`conditions.locations.included_locations` / `excluded_locations`); CA automation |
| `id` | Fully-qualified Graph ID (`/identity/conditionalAccess/namedLocations/<object_id>`) | Import, diagnostics |
| `display_name` | Display name | Audit, drift reports, policy documentation |
| `location_type` | `"ip"` or `"country"` | Caller logic branching on location kind (e.g. CAE eligibility) |
| `ip_ranges` | Configured IP CIDR ranges; `null` for country locations | Reporting, validation |
| `trusted` | Whether the IP location is trusted; `null` for country locations | Risk/CAE posture checks |
| `countries_and_regions` | Configured ISO 3166-2 codes; `null` for IP locations | Reporting, geo-policy audit |

No credential, password, or secret outputs — this resource exposes none, so there are
**no `sensitive` / write-only outputs**.

## Provider notes / gotchas (validated 2026-06-18 against hashicorp/azuread v3.9.0)
- **Exactly one of `ip` / `country`.** Both variables default to `null`; a `validation {}`
  block enforces XOR. "Neither" and "both" are rejected at plan time. Cross-variable
  validation requires Terraform ≥ 1.9 (covered by the `>= 1.12.0` floor).
- **Switching `ip` ↔ `country` is destructive. # IMMUTABLE (type).** It forces
  destroy/recreate and the new object receives a **new `object_id`** — every CA policy
  referencing the old ID must be re-wired. `display_name` and intra-block contents
  (ranges, codes, `trusted`) update in place.
- **CIDR `/8` floor is server-enforced.** Every IP range must be public, in CIDR notation,
  with a prefix **`/8` or larger** (MS Learn: masks greater than `/8`). The module validates
  CIDR *shape* with `can(cidrhost(...))`; the `/8` floor and public-address rule are enforced
  by Graph (a bad prefix returns a `400` on apply, not at validation).
- **Trusted locations can't be deleted while trusted.** Set `ip.trusted = false` and apply
  before destroying — expect a two-step teardown. `trusted` is IP-only and feeds Entra ID
  Protection risk scoring + CAE.
- **CAE sees IP locations only.** Continuous Access Evaluation enforces location changes in
  near-real-time only for IP-based named locations; country/region and `authenticatorAppGps`
  locations fall back to a one-hour token. For strict enforcement, define IP locations
  covering all IPv4 **and** IPv6 egress.
- **`authenticatorAppGps` needs the Authenticator app** and prompts users for GPS — unsuitable
  for unattended workloads. Default `clientIpAddress` is the safe choice.
- **Tenant limits:** ≤ **195** named locations per tenant; ≤ **2000** IP ranges per location.
- **API rate limit:** **1 request/second** — reduce `-parallelism` and extend `timeouts` for
  large batches (Terraform auto-backs-off and retries).
- **Soft-delete:** deleted named locations are restorable for **30 days**.
- **No `tags`** (resource does not support them) and **no `resource_group_name`**
  (tenant-scoped). The only tail variable is `timeouts` (create/read/update/delete).

## Design decisions
- **Single resource, one location per call.** No child collections; model multiple named
  locations as multiple module calls or a `for_each` over the module. Keeps each location
  independently planned and destroyed.
- **No `data.azuread_named_location` block.** A creation module should not silently read
  an existing object; lookup is a consumer concern, left out to keep `main.tf` a pure
  renderer with no plan-time reads.
- **`object_id` is the primary output** — the universal key CA policies consume — consistent
  with every other `terraform-azuread-*` module.
