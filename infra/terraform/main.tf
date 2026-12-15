terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

resource "azurerm_resource_group" "app" {
  name     = "doctongue-rg"
  location = var.location
}

resource "azurerm_log_analytics_workspace" "app" {
  name                = "doctongue-logs"
  location            = azurerm_resource_group.app.location
  resource_group_name = azurerm_resource_group.app.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
}

resource "azurerm_container_app_environment" "app" {
  name                       = "doctongue-env"
  location                   = azurerm_resource_group.app.location
  resource_group_name        = azurerm_resource_group.app.name
  log_analytics_workspace_id = azurerm_log_analytics_workspace.app.id
}

resource "azurerm_storage_account" "app" {
  name                       = var.storage_account_name
  resource_group_name        = azurerm_resource_group.app.name
  location                   = azurerm_resource_group.app.location
  account_tier               = "Standard"
  account_replication_type   = "LRS"
  min_tls_version            = "TLS1_2"
  https_traffic_only_enabled = true
}

resource "azurerm_storage_share" "backend_data" {
  name                 = "doctongue-data"
  storage_account_name = azurerm_storage_account.app.name
  quota                = 50
}

resource "azurerm_container_app_environment_storage" "backend_data" {
  name                         = "backend-data"
  container_app_environment_id = azurerm_container_app_environment.app.id
  account_name                 = azurerm_storage_account.app.name
  share_name                   = azurerm_storage_share.backend_data.name
  access_key                   = azurerm_storage_account.app.primary_access_key
  access_mode                  = "ReadWrite"
}

resource "azurerm_container_app" "backend" {
  name                         = "doctongue-api"
  container_app_environment_id = azurerm_container_app_environment.app.id
  resource_group_name          = azurerm_resource_group.app.name
  revision_mode                = "Single"

  secret {
    name  = "openrouter-api-key"
    value = var.openrouter_api_key
  }

  ingress {
    external_enabled = false
    target_port      = 8000
    transport        = "http"

    traffic_weight {
      percentage      = 100
      latest_revision = true
    }
  }

  template {
    min_replicas = 1
    max_replicas = 1

    volume {
      name         = "backend-data"
      storage_name = azurerm_container_app_environment_storage.backend_data.name
      storage_type = "AzureFile"
    }

    container {
      name   = "backend"
      image  = var.backend_image
      cpu    = 0.5
      memory = "1Gi"

      env {
        name  = "LLM_PROVIDER"
        value = "openrouter"
      }

      env {
        name  = "EMBEDDING_PROVIDER"
        value = "openrouter"
      }

      env {
        name        = "OPENROUTER_API_KEY"
        secret_name = "openrouter-api-key"
      }

      env {
        name  = "STORAGE_ROOT"
        value = "/app/data"
      }

      env {
        name  = "REDIS_URL"
        value = var.redis_url
      }

      volume_mounts {
        name = "backend-data"
        path = "/app/data"
      }
    }
  }
}

resource "azurerm_container_app" "frontend" {
  count = var.frontend_image == "" ? 0 : 1

  name                         = "doctongue-web"
  container_app_environment_id = azurerm_container_app_environment.app.id
  resource_group_name          = azurerm_resource_group.app.name
  revision_mode                = "Single"

  ingress {
    external_enabled = true
    target_port      = 3000
    transport        = "http"

    traffic_weight {
      percentage      = 100
      latest_revision = true
    }
  }

  template {
    min_replicas = 1
    max_replicas = 2

    container {
      name   = "frontend"
      image  = var.frontend_image
      cpu    = 0.5
      memory = "1Gi"
    }
  }
}
