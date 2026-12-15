output "backend_internal_fqdn" {
  description = "Internal backend address used by the frontend Next.js rewrite."
  value       = azurerm_container_app.backend.latest_revision_fqdn
}

output "frontend_url" {
  description = "Public frontend URL; null until a frontend image is deployed."
  value       = try("https://${azurerm_container_app.frontend[0].latest_revision_fqdn}", null)
}
