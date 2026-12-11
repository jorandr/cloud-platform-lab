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

variable "vpc_cidr" {
  description = "Address range of the lab network"
  type        = string
  default     = "10.20.0.0/16"
}

variable "media_buckets" {
  description = "Media buckets and how many days objects live in each"
  type        = map(number)
  default = {
    uploads = 7  # raw takes: only needed until the render finishes
    renders = 30 # finished reels: long enough for Postiz to pick them up
  }
}
