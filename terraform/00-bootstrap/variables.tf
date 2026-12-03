variable "region" {
  description = "Single region for the whole lab (see ADR-001)"
  type        = string
  default     = "eu-north-1"
}

variable "lab_account_id" {
  description = "The only AWS account this code is allowed to touch"
  type        = string
  default     = "045878925532"
}
