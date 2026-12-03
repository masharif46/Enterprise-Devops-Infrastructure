variable "region" {
  type    = string
  default = "ap-southeast-1"
}
variable "name" {
  type    = string
  default = "portfolio-devops"
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,30}$", var.name))
    error_message = "Use 3-31 lowercase letters, digits and hyphens."
  }
}
variable "kubernetes_version" {
  description = "A standard-support EKS version available in the selected region. Verify with AWS before applying."
  type        = string
}
variable "api_cidrs" {
  description = "Explicit trusted public IPv4 CIDRs for EKS API access (including the optional CI runner egress)."
  type        = list(string)
  validation {
    condition     = length(var.api_cidrs) > 0 && alltrue([for c in var.api_cidrs : can(cidrnetmask(c)) && try(tonumber(split("/", c)[1]), 0) >= 24])
    error_message = "Provide trusted IPv4 CIDRs /24 or narrower; never 0.0.0.0/0."
  }
}
variable "node_instance_type" {
  type    = string
  default = "t3.medium"
}
variable "github_repository" {
  description = "Optional owner/repository for the GitHub OIDC role; empty disables cloud CD."
  type        = string
  default     = ""
  validation {
    condition     = var.github_repository == "" || can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", var.github_repository))
    error_message = "Provide owner/repository or leave empty."
  }
}
variable "github_oidc_provider_arn" {
  description = "ARN of the existing GitHub OIDC provider in this AWS account; required only when enabling cloud CD."
  type        = string
  default     = ""
}
variable "enable_ansible_host" {
  type    = bool
  default = false
}
variable "ansible_key_name" {
  description = "Existing EC2 key pair name in this region (optional Linux VM only)."
  type        = string
  default     = ""
}
variable "ansible_ssh_cidr" {
  description = "Trusted /32 IPv4 address for the optional VM."
  type        = string
  default     = ""
}

variable "expected_account_id" {
  description = "Optional expected sandbox account ID; set by real AWS automation."
  type        = string
  default     = ""
  validation {
    condition     = var.expected_account_id == "" || can(regex("^[0-9]{12}$", var.expected_account_id))
    error_message = "Expected AWS account ID must be empty or 12 digits."
  }
}
