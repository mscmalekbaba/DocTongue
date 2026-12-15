variable "location" {
  description = "Azure region for the DocTongue resources."
  type        = string
  default     = "eastus"
}

variable "subscription_id" {
  description = "Azure subscription ID in which to deploy DocTongue."
  type        = string
}

variable "storage_account_name" {
  description = "Globally unique, 3-24 character lowercase Azure Storage account name."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "Use 3-24 lowercase letters and numbers for the storage account name."
  }
}

variable "backend_image" {
  description = "Pullable container image for the DocTongue FastAPI backend."
  type        = string
}

variable "frontend_image" {
  description = "Pullable frontend image; leave empty for the initial backend-only apply."
  type        = string
  default     = ""
}

variable "openrouter_api_key" {
  description = "OpenRouter API key used for chat and embeddings."
  type        = string
  sensitive   = true
}

variable "redis_url" {
  description = "Redis URL for chat memory; defaults to the app's in-process fallback."
  type        = string
  default     = "redis://localhost:6379/0"
}
