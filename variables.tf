variable "display_name" {
 description = <<EOT
The friendly name for this named location. Must be unique within the tenant —
a duplicate display_name silently creates a second, separate named location.
Updatable in place; changing it does NOT force replacement.
EOT
 type = string

 validation {
 condition = length(trimspace(var.display_name)) > 0
 error_message = "display_name must be a non-empty string."
 }
}

variable "ip" {
 description = <<EOT
Optional IP-based named location configuration. Provide EITHER `ip` OR `country`,
never both and never neither — exactly one is required.

# IMMUTABLE (type): switching a named location between `ip` and `country`
# forces destroy/recreate of the resource.

object({
 ip_ranges = list(string) # IPv4 CIDR (e.g. "1.2.3.4/32") or IPv6 CIDR. Each prefix must be /8 or larger.
 trusted = optional(bool, false) # Whether sign-ins from these ranges are treated as trusted.
})
EOT
 type = object({
 ip_ranges = list(string)
 trusted = optional(bool, false)
 })
 default = null

 validation {
 condition = (var.ip != null) != (var.country != null)
 error_message = "Exactly one of `ip` or `country` must be specified — provide one block, not both and not neither."
 }

 validation {
 condition = var.ip == null ? true: length(var.ip.ip_ranges) > 0
 error_message = "ip.ip_ranges must contain at least one CIDR range."
 }

 validation {
 condition = var.ip == null ? true: alltrue([for r in var.ip.ip_ranges: can(cidrhost(r, 0))])
 error_message = "Every entry in ip.ip_ranges must be valid CIDR notation (e.g. \"1.2.3.4/32\" or an IPv6 CIDR). Each prefix must be /8 or larger."
 }
}

variable "country" {
 description = <<EOT
Optional country/region-based named location configuration. Provide EITHER
`country` OR `ip`, never both and never neither — exactly one is required.

# IMMUTABLE (type): switching a named location between `country` and `ip`
# forces destroy/recreate of the resource.

object({
 countries_and_regions = list(string) # Two-letter ISO 3166-2 codes (e.g. "US", "GB").
 country_lookup_method = optional(string, "clientIpAddress") # "clientIpAddress" or "authenticatorAppGps".
 include_unknown_countries_and_regions = optional(bool, false) # Include IPs that don't map to a country/region.
})
EOT
 type = object({
 countries_and_regions = list(string)
 country_lookup_method = optional(string, "clientIpAddress")
 include_unknown_countries_and_regions = optional(bool, false)
 })
 default = null

 validation {
 condition = var.country == null ? true: length(var.country.countries_and_regions) > 0
 error_message = "country.countries_and_regions must contain at least one country/region code."
 }

 validation {
 condition = var.country == null ? true: alltrue([for c in var.country.countries_and_regions: length(c) == 2])
 error_message = "Every entry in country.countries_and_regions must be a two-letter ISO 3166-2 code (e.g. \"US\", \"GB\")."
 }

 validation {
 condition = var.country == null ? true: contains(["clientIpAddress", "authenticatorAppGps"], var.country.country_lookup_method)
 error_message = "country.country_lookup_method must be one of: clientIpAddress, authenticatorAppGps."
 }
}

variable "timeouts" {
 description = "Optional Terraform operation timeouts for this resource."
 type = object({
 create = optional(string)
 read = optional(string)
 update = optional(string)
 delete = optional(string)
 })
 default = {}
}
