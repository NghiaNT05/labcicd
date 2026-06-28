variable "name" {
  description = "Tên security group"
  type        = string
}

variable "description" {
  description = "Mô tả security group"
  type        = string
  default     = "Managed by Terraform"
}

variable "vpc_id" {
  description = "VPC chứa security group"
  type        = string
}

variable "ingress_rules" {
  description = "Danh sách ingress rules; mỗi rule dùng cidr_blocks HOẶC source_security_group_id"
  type = list(object({
    description              = string
    from_port                = number
    to_port                  = number
    protocol                 = optional(string, "tcp")
    cidr_blocks              = optional(list(string), [])
    source_security_group_id = optional(string, null)
  }))
  default = []
}

variable "tags" {
  description = "Tag bổ sung"
  type        = map(string)
  default     = {}
}
