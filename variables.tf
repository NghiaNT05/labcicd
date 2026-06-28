variable "region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Prefix for resource names and tags"
  type        = string
  default     = "labcicd"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "subnet_cidr" {
  description = "CIDR block for the shared public subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "availability_zone" {
  description = "Availability zone for the subnet"
  type        = string
  default     = "us-east-1a"
}

variable "public_key_path" {
  description = "Path to the SSH public key used for the EC2 key pair"
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}

variable "ssh_allowed_cidr" {
  description = "CIDR allowed to reach SSH (22) and the Jenkins/Forgejo UIs, e.g. 203.0.113.10/32"
  type        = string
}

variable "vm1_instance_type" {
  description = "Instance type for VM1 (Jenkins + Forgejo + nginx)"
  type        = string
  default     = "t3.medium"
}

variable "vm2_instance_type" {
  description = "Instance type for VM2 (web app)"
  type        = string
  default     = "t3.small"
}

variable "web_app_port" {
  description = "Public application port on VM2"
  type        = number
  default     = 8000
}

variable "root_volume_size" {
  description = "Root volume size (GB) for each instance"
  type        = number
  default     = 20
}
