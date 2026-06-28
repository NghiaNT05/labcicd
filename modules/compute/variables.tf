variable "name" {
  description = "Tên (tag Name) của instance"
  type        = string
}

variable "ami_id" {
  description = "AMI ID"
  type        = string
}

variable "instance_type" {
  description = "Loại instance EC2"
  type        = string
}

variable "subnet_id" {
  description = "Subnet đặt instance"
  type        = string
}

variable "key_name" {
  description = "Tên key pair để SSH"
  type        = string
}

variable "security_group_ids" {
  description = "Danh sách security group gắn vào instance"
  type        = list(string)
}

variable "root_volume_size" {
  description = "Dung lượng đĩa gốc (GB)"
  type        = number
  default     = 20
}

variable "tags" {
  description = "Tag bổ sung"
  type        = map(string)
  default     = {}
}
