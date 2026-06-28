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
