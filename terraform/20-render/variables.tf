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

# The image that renders run with (ADR-006). It is the short commit of the
# private template repo (jorandr/contenido). Changing it is a PR: the plan
# shows exactly which code the next renders will use.
variable "image_tag" {
  description = "Commit of the template repo the render image was built from"
  type        = string
  default     = "4d6ac9cd9187"

  validation {
    condition     = can(regex("^[0-9a-f]{12}$", var.image_tag))
    error_message = "image_tag must be a 12-character short commit hash."
  }
}
