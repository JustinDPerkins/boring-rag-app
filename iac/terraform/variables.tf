# Variables for Terraform demo
# Note: Some secrets are intentionally hardcoded for demo purposes

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "production"
}

variable "db_password" {
  description = "Database password"
  type        = string
  default     = "SuperSecret123!"  # VULNERABILITY: Default password
  sensitive   = true
}

variable "api_key" {
  description = "External API key"
  type        = string
  default     = "sk_live_4eC39HqLyjWDarjtT1zdp7dc"  # VULNERABILITY: Hardcoded
}
