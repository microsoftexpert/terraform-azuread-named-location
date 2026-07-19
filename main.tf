resource "azuread_named_location" "this" {
 display_name = var.display_name

 dynamic "ip" {
 for_each = var.ip != null ? [var.ip]: []
 content {
 ip_ranges = ip.value.ip_ranges
 trusted = try(ip.value.trusted, false)
 }
 }

 dynamic "country" {
 for_each = var.country != null ? [var.country]: []
 content {
 countries_and_regions = country.value.countries_and_regions
 country_lookup_method = try(country.value.country_lookup_method, "clientIpAddress")
 include_unknown_countries_and_regions = try(country.value.include_unknown_countries_and_regions, false)
 }
 }

 dynamic "timeouts" {
 for_each = length(keys(var.timeouts)) > 0 ? [1]: []
 content {
 create = try(var.timeouts.create, null)
 read = try(var.timeouts.read, null)
 update = try(var.timeouts.update, null)
 delete = try(var.timeouts.delete, null)
 }
 }
}
