variable "name" {
  description = "Name tag for the internet gateway"
  type        = string
}

variable "vpc_id" {
  description = "VPC to attach the internet gateway to"
  type        = string
}

variable "tags" {
  description = "Additional tags"
  type        = map(string)
  default     = {}
}
