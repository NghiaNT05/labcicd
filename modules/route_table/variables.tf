variable "name" {
  description = "Name tag for the route table"
  type        = string
}

variable "vpc_id" {
  description = "VPC the route table belongs to"
  type        = string
}

variable "igw_id" {
  description = "Internet gateway ID for the default (0.0.0.0/0) route"
  type        = string
}

variable "subnet_ids" {
  description = "Subnets to associate with this route table"
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Additional tags"
  type        = map(string)
  default     = {}
}
