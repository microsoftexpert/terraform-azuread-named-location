output "object_id" {
 description = "The object ID of the named location — the universal key referenced by Conditional Access policy location conditions (included/excluded locations)."
 value = azuread_named_location.this.object_id
}

output "id" {
 description = "The fully-qualified Terraform/Graph ID of the named location (/identity/conditionalAccess/namedLocations/<object_id>)."
 value = azuread_named_location.this.id
}

output "display_name" {
 description = "The display name of the named location."
 value = azuread_named_location.this.display_name
}

output "location_type" {
 description = "Which kind of named location was created: \"ip\" or \"country\"."
 value = var.ip != null ? "ip": "country"
}

output "ip_ranges" {
 description = "The configured IP CIDR ranges. Null when this is a country-based named location."
 value = try(one(azuread_named_location.this.ip[*]).ip_ranges, null)
}

output "trusted" {
 description = "Whether the IP named location is trusted. Null when this is a country-based named location."
 value = try(one(azuread_named_location.this.ip[*]).trusted, null)
}

output "countries_and_regions" {
 description = "The configured ISO 3166-2 country/region codes. Null when this is an IP-based named location."
 value = try(one(azuread_named_location.this.country[*]).countries_and_regions, null)
}
