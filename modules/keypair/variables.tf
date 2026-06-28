variable "key_name" {
  description = "Tên aws_key_pair"
  type        = string
}

variable "public_key_path" {
  description = "Đường dẫn tới file public key"
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}
