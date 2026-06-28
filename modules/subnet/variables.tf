variable "name" {
  description = "Name tag for the subnet"
  type        = string
}

variable "vpc_id" {
  description = "VPC the subnet belongs to"
  type        = string
}

variable "cidr_block" {
  description = "CIDR block for the subnet"
  type        = string
}

variable "availability_zone" {
  description = "Availability zone for the subnet"
  type        = string
}

variable "map_public_ip_on_launch" {
  description = "Auto-assign public IPs to instances launched in this subnet"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Additional tags"
  type        = map(string)
  default     = {}
}
