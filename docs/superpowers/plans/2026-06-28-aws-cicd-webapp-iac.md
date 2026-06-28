# AWS CI/CD + Web App IaC — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Dựng module Terraform tạo 2 EC2 (Ubuntu 24.04, cùng default-VPC subnet, public IP) — VM1 cho Jenkins/Forgejo/nginx, VM2 cho web app — chỉ phần hạ tầng, không cài phần mềm.

**Architecture:** Root config gọi 4 module tái dùng: `network` (data lookup default VPC + subnet), `keypair` (aws_key_pair từ public key cục bộ), `security_group` (SG tham số hóa, gọi 2 lần), `compute` (EC2, gọi 2 lần). SG VM2 cho phép port 22 từ SG VM1 để Jenkins deploy qua SSH.

**Tech Stack:** Terraform >= 1.5 (đã có v1.15.5), provider `hashicorp/aws ~> 5.0`, AWS region `us-east-1`, local state.

**Lưu ý kiểm thử (IaC):** Không có unit-test framework. "Test" của mỗi task là `terraform fmt` (định dạng) và — sau khi wiring xong — `terraform init` + `terraform validate` (không cần AWS credentials). `terraform plan/apply` cần credentials thật và do người dùng chạy.

**Tiền đề:** spec tại `docs/superpowers/specs/2026-06-28-aws-cicd-webapp-iac-design.md`. `.gitignore` đã có sẵn trong repo.

---

### Task 1: Root skeleton — versions, provider, variables

**Files:**
- Create: `versions.tf`
- Create: `providers.tf`
- Create: `variables.tf`

- [ ] **Step 1: Verify terraform có sẵn**

Run: `terraform version`
Expected: `Terraform v1.x` (>= 1.5)

- [ ] **Step 2: Tạo `versions.tf`**

```hcl
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}
```

- [ ] **Step 3: Tạo `providers.tf`**

```hcl
provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = var.project
      ManagedBy = "terraform"
    }
  }
}
```

- [ ] **Step 4: Tạo `variables.tf`**

```hcl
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
```

- [ ] **Step 5: Format & commit**

```bash
terraform fmt
git add versions.tf providers.tf variables.tf
git commit -m "feat: root skeleton terraform (versions, provider, variables)"
```

---

### Task 2: Module `network` — default VPC + subnet

**Files:**
- Create: `modules/network/variables.tf`
- Create: `modules/network/main.tf`
- Create: `modules/network/outputs.tf`

- [ ] **Step 1: Tạo `modules/network/variables.tf`**

```hcl
variable "availability_zone" {
  description = "AZ để chọn subnet (để trống = subnet đầu tiên)"
  type        = string
  default     = ""
}
```

- [ ] **Step 2: Tạo `modules/network/main.tf`**

```hcl
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }

  dynamic "filter" {
    for_each = var.availability_zone == "" ? [] : [var.availability_zone]
    content {
      name   = "availability-zone"
      values = [filter.value]
    }
  }
}
```

- [ ] **Step 3: Tạo `modules/network/outputs.tf`**

```hcl
output "vpc_id" {
  description = "ID của default VPC"
  value       = data.aws_vpc.default.id
}

output "subnet_id" {
  description = "Subnet được chọn (cả 2 VM dùng chung)"
  value       = tolist(data.aws_subnets.default.ids)[0]
}
```

- [ ] **Step 4: Format & commit**

```bash
terraform fmt -recursive modules/network
git add modules/network
git commit -m "feat: module network (default VPC + subnet lookup)"
```

---

### Task 3: Module `keypair` — aws_key_pair từ public key

**Files:**
- Create: `modules/keypair/variables.tf`
- Create: `modules/keypair/main.tf`
- Create: `modules/keypair/outputs.tf`

- [ ] **Step 1: Tạo `modules/keypair/variables.tf`**

```hcl
variable "key_name" {
  description = "Tên aws_key_pair"
  type        = string
}

variable "public_key_path" {
  description = "Đường dẫn tới file public key"
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}
```

- [ ] **Step 2: Tạo `modules/keypair/main.tf`**

```hcl
resource "aws_key_pair" "this" {
  key_name   = var.key_name
  public_key = file(pathexpand(var.public_key_path))
}
```

- [ ] **Step 3: Tạo `modules/keypair/outputs.tf`**

```hcl
output "key_name" {
  description = "Tên key pair đã tạo"
  value       = aws_key_pair.this.key_name
}
```

- [ ] **Step 4: Format & commit**

```bash
terraform fmt -recursive modules/keypair
git add modules/keypair
git commit -m "feat: module keypair (aws_key_pair từ public key cục bộ)"
```

---

### Task 4: Module `security_group` — SG tái dùng

**Files:**
- Create: `modules/security_group/variables.tf`
- Create: `modules/security_group/main.tf`
- Create: `modules/security_group/outputs.tf`

- [ ] **Step 1: Tạo `modules/security_group/variables.tf`**

```hcl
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
    from_port               = number
    to_port                 = number
    protocol                = optional(string, "tcp")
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
```

- [ ] **Step 2: Tạo `modules/security_group/main.tf`**

```hcl
resource "aws_security_group" "this" {
  name        = var.name
  description = var.description
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = var.name })

  dynamic "ingress" {
    for_each = var.ingress_rules
    content {
      description     = ingress.value.description
      from_port       = ingress.value.from_port
      to_port         = ingress.value.to_port
      protocol        = ingress.value.protocol
      cidr_blocks     = length(ingress.value.cidr_blocks) > 0 ? ingress.value.cidr_blocks : null
      security_groups = ingress.value.source_security_group_id != null ? [ingress.value.source_security_group_id] : null
    }
  }

  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
```

- [ ] **Step 3: Tạo `modules/security_group/outputs.tf`**

```hcl
output "security_group_id" {
  description = "ID của security group"
  value       = aws_security_group.this.id
}
```

- [ ] **Step 4: Format & commit**

```bash
terraform fmt -recursive modules/security_group
git add modules/security_group
git commit -m "feat: module security_group tái dùng (ingress rules tham số hóa)"
```

---

### Task 5: Module `compute` — EC2 instance

**Files:**
- Create: `modules/compute/variables.tf`
- Create: `modules/compute/main.tf`
- Create: `modules/compute/outputs.tf`

- [ ] **Step 1: Tạo `modules/compute/variables.tf`**

```hcl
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
```

- [ ] **Step 2: Tạo `modules/compute/main.tf`**

```hcl
resource "aws_instance" "this" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  key_name                    = var.key_name
  vpc_security_group_ids      = var.security_group_ids
  associate_public_ip_address = true

  root_block_device {
    volume_size = var.root_volume_size
    volume_type = "gp3"
  }

  tags = merge(var.tags, { Name = var.name })
}
```

- [ ] **Step 3: Tạo `modules/compute/outputs.tf`**

```hcl
output "instance_id" {
  description = "ID instance"
  value       = aws_instance.this.id
}

output "public_ip" {
  description = "Public IP"
  value       = aws_instance.this.public_ip
}

output "private_ip" {
  description = "Private IP"
  value       = aws_instance.this.private_ip
}
```

- [ ] **Step 4: Format & commit**

```bash
terraform fmt -recursive modules/compute
git add modules/compute
git commit -m "feat: module compute (EC2 instance có public IP)"
```

---

### Task 6: Root wiring — main, outputs, tfvars example + validate

**Files:**
- Create: `main.tf`
- Create: `outputs.tf`
- Create: `terraform.tfvars.example`

- [ ] **Step 1: Tạo `main.tf`**

```hcl
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd*/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

module "network" {
  source            = "./modules/network"
  availability_zone = var.availability_zone
}

module "keypair" {
  source          = "./modules/keypair"
  key_name        = "${var.project}-key"
  public_key_path = var.public_key_path
}

module "sg_cicd" {
  source      = "./modules/security_group"
  name        = "${var.project}-cicd-sg"
  description = "SG cho VM1: Jenkins, Forgejo, nginx"
  vpc_id      = module.network.vpc_id

  ingress_rules = [
    {
      description = "SSH admin"
      from_port   = 22
      to_port     = 22
      cidr_blocks = [var.ssh_allowed_cidr]
    },
    {
      description = "HTTP (nginx)"
      from_port   = 80
      to_port     = 80
      cidr_blocks = ["0.0.0.0/0"]
    },
    {
      description = "HTTPS (nginx, push Forgejo qua HTTPS)"
      from_port   = 443
      to_port     = 443
      cidr_blocks = ["0.0.0.0/0"]
    },
    {
      description = "Jenkins UI"
      from_port   = 8080
      to_port     = 8080
      cidr_blocks = [var.ssh_allowed_cidr]
    },
    {
      description = "Forgejo UI"
      from_port   = 3000
      to_port     = 3000
      cidr_blocks = [var.ssh_allowed_cidr]
    },
  ]
}

module "sg_webapp" {
  source      = "./modules/security_group"
  name        = "${var.project}-webapp-sg"
  description = "SG cho VM2: web app"
  vpc_id      = module.network.vpc_id

  ingress_rules = [
    {
      description = "SSH admin"
      from_port   = 22
      to_port     = 22
      cidr_blocks = [var.ssh_allowed_cidr]
    },
    {
      description              = "SSH deploy từ VM1 (Jenkins)"
      from_port                = 22
      to_port                  = 22
      source_security_group_id = module.sg_cicd.security_group_id
    },
    {
      description = "HTTP"
      from_port   = 80
      to_port     = 80
      cidr_blocks = ["0.0.0.0/0"]
    },
    {
      description = "HTTPS"
      from_port   = 443
      to_port     = 443
      cidr_blocks = ["0.0.0.0/0"]
    },
    {
      description = "Web app port"
      from_port   = var.web_app_port
      to_port     = var.web_app_port
      cidr_blocks = ["0.0.0.0/0"]
    },
  ]
}

module "vm1" {
  source             = "./modules/compute"
  name               = "${var.project}-vm1-cicd"
  ami_id             = data.aws_ami.ubuntu.id
  instance_type      = var.vm1_instance_type
  subnet_id          = module.network.subnet_id
  key_name           = module.keypair.key_name
  security_group_ids = [module.sg_cicd.security_group_id]
  root_volume_size   = var.root_volume_size
}

module "vm2" {
  source             = "./modules/compute"
  name               = "${var.project}-vm2-webapp"
  ami_id             = data.aws_ami.ubuntu.id
  instance_type      = var.vm2_instance_type
  subnet_id          = module.network.subnet_id
  key_name           = module.keypair.key_name
  security_group_ids = [module.sg_webapp.security_group_id]
  root_volume_size   = var.root_volume_size
}
```

- [ ] **Step 2: Tạo `outputs.tf`**

```hcl
output "vpc_id" {
  description = "Default VPC ID"
  value       = module.network.vpc_id
}

output "subnet_id" {
  description = "Subnet dùng chung"
  value       = module.network.subnet_id
}

output "vm1_public_ip" {
  description = "Public IP VM1 (Jenkins/Forgejo/nginx)"
  value       = module.vm1.public_ip
}

output "vm2_public_ip" {
  description = "Public IP VM2 (web app)"
  value       = module.vm2.public_ip
}

output "vm1_private_ip" {
  description = "Private IP VM1"
  value       = module.vm1.private_ip
}

output "vm2_private_ip" {
  description = "Private IP VM2"
  value       = module.vm2.private_ip
}

output "ssh_vm1" {
  description = "Lệnh SSH vào VM1"
  value       = "ssh ubuntu@${module.vm1.public_ip}"
}

output "ssh_vm2" {
  description = "Lệnh SSH vào VM2"
  value       = "ssh ubuntu@${module.vm2.public_ip}"
}
```

- [ ] **Step 3: Tạo `terraform.tfvars.example`**

```hcl
# Bắt buộc: CIDR được phép SSH và truy cập Jenkins/Forgejo UI.
# Lấy IP hiện tại: curl -s ifconfig.me  → thêm "/32"
ssh_allowed_cidr = "203.0.113.10/32"

# Tùy chọn (bỏ comment để ghi đè default)
# region            = "us-east-1"
# project           = "labcicd"
# public_key_path   = "~/.ssh/id_rsa.pub"
# vm1_instance_type = "t3.medium"
# vm2_instance_type = "t3.small"
# web_app_port      = 8000
# root_volume_size  = 20
```

- [ ] **Step 4: Đảm bảo có SSH public key (cho key pair & validate)**

```bash
test -f ~/.ssh/id_rsa.pub || ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa -N ""
```
Expected: file `~/.ssh/id_rsa.pub` tồn tại.

- [ ] **Step 5: Format, init, validate**

```bash
terraform fmt -recursive
terraform init -input=false
terraform validate
```
Expected: `Success! The configuration is valid.`

- [ ] **Step 6: Commit**

```bash
git add main.tf outputs.tf terraform.tfvars.example .terraform.lock.hcl
git commit -m "feat: root wiring (AMI lookup, modules, outputs) + validate pass"
```

---

### Task 7: README

**Files:**
- Create: `README.md`

- [ ] **Step 1: Tạo `README.md`**

````markdown
# labcicd — IaC AWS cho CI/CD + Web App

Terraform dựng 2 EC2 (Ubuntu 24.04, cùng subnet default VPC, public IP) ở `us-east-1`:

- **VM1** — Jenkins + Forgejo (git) + nginx
- **VM2** — web app phục vụ internet

Chỉ tạo hạ tầng (mạng, security group, key pair, EC2). Cài đặt phần mềm làm riêng.

## Yêu cầu

- Terraform >= 1.5, AWS CLI đã cấu hình credentials (`aws configure`)
- SSH public key tại `~/.ssh/id_rsa.pub` (hoặc trỏ `public_key_path`)

## Sử dụng

```bash
cp terraform.tfvars.example terraform.tfvars
# sửa ssh_allowed_cidr = "<IP của bạn>/32"  (curl -s ifconfig.me)

terraform init
terraform plan
terraform apply
```

Sau apply, lấy IP từ output: `terraform output`.

## Cổng mở

| VM | Cổng | Nguồn |
|----|------|-------|
| VM1 | 22 | `ssh_allowed_cidr` |
| VM1 | 80, 443 | 0.0.0.0/0 |
| VM1 | 8080 (Jenkins), 3000 (Forgejo) | `ssh_allowed_cidr` |
| VM2 | 22 | `ssh_allowed_cidr` + SG của VM1 (deploy) |
| VM2 | 80, 443, `web_app_port` | 0.0.0.0/0 |

Push code Forgejo qua HTTPS. Jenkins deploy sang VM2 qua SSH (port 22 từ SG VM1).

## Cấu trúc

```
modules/network          default VPC + subnet
modules/keypair          aws_key_pair
modules/security_group   SG tái dùng
modules/compute          EC2 instance
```

## Dọn dẹp

```bash
terraform destroy
```
````

- [ ] **Step 2: Commit**

```bash
git add README.md
git commit -m "docs: README hướng dẫn sử dụng"
```

---

## Self-Review

**Spec coverage:**
- Module network/keypair/security_group/compute → Task 2/3/4/5 ✓
- Root versions/providers/variables/main/outputs/tfvars → Task 1, 6 ✓
- SG rules VM1 & VM2 (gồm SG-to-SG deploy) → Task 6 Step 1 ✓
- AMI Ubuntu 24.04 Canonical → Task 6 Step 1 ✓
- Outputs public/private IP + ssh command → Task 6 Step 2 ✓
- README → Task 7 ✓
- `.gitignore` → đã có sẵn trong repo ✓

**Placeholder scan:** không có TBD/TODO; mọi step có code/command cụ thể ✓

**Type consistency:** `ingress_rules` object dùng `cidr_blocks`/`source_security_group_id` nhất quán giữa module (Task 4) và lời gọi (Task 6); output `security_group_id`, `subnet_id`, `vpc_id`, `key_name`, `public_ip`, `private_ip` khớp giữa module và root ✓
