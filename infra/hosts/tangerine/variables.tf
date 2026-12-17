variable "cf_api_token" {
  type      = string
  sensitive = true
}

variable "hetzner_api_token" {
  type      = string
  sensitive = true
}

variable "secrets_location" {
  type = string
}

variable "account_id" {
  type = string
}

variable "zone_a" {
  type = object({
    zone_id = string
    domain  = string
  })
}

variable "zone_b" {
  type = object({
    zone_id = string
    domain  = string
  })
  default = null
}
variable "tags" {
  default = ["owner:terraform", "repository:iac"]
}
