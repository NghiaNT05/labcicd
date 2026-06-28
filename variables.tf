variable "region" {
  description = "AWS region để deploy"
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Prefix cho tên tài nguyên và tag"
  type        = string
  default     = "labcicd"
}

variable "public_key_path" {
  description = "Đường dẫn tới SSH public key dùng tạo aws_key_pair"
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}

variable "ssh_allowed_cidr" {
  description = "CIDR được phép SSH (22) và truy cập Jenkins/Forgejo UI, ví dụ 203.0.113.10/32"
  type        = string
}

variable "vm1_instance_type" {
  description = "Instance type cho VM1 (Jenkins + Forgejo + nginx)"
  type        = string
  default     = "t3.medium"
}

variable "vm2_instance_type" {
  description = "Instance type cho VM2 (web app)"
  type        = string
  default     = "t3.small"
}

variable "web_app_port" {
  description = "Cổng app công khai trên VM2"
  type        = number
  default     = 8000
}

variable "root_volume_size" {
  description = "Dung lượng đĩa gốc (GB) cho mỗi VM"
  type        = number
  default     = 20
}

variable "availability_zone" {
  description = "AZ để chọn subnet (để trống = subnet đầu tiên của default VPC)"
  type        = string
  default     = ""
}
