# Thiết kế: IaC AWS cho hạ tầng CI/CD + Web App

Ngày: 2026-06-28

## 1. Mục tiêu

Dùng Terraform dựng hạ tầng trên AWS gồm **2 máy ảo (EC2) cùng một subnet, đều có public IP**:

- **VM1 — CI/Git server**: chạy Jenkins, Forgejo (git server) và nginx (reverse proxy).
- **VM2 — Web app**: chạy ứng dụng web phục vụ internet.

Jenkins ở VM1 build rồi **deploy sang VM2 qua SSH**.

## 2. Quyết định đã chốt

| Hạng mục | Lựa chọn |
|---|---|
| Phạm vi Terraform | Chỉ hạ tầng (bare): VPC lookup, subnet, security group, key pair, EC2. **Không** cài phần mềm. |
| Region | `us-east-1` |
| Terraform state | Local |
| Mạng | Dùng **default VPC** + 1 default subnet (cả 2 VM cùng subnet) |
| SSH key | `aws_key_pair` tạo từ public key cục bộ (`~/.ssh/id_rsa.pub`) |
| OS | Ubuntu 24.04 LTS (Canonical, owner `099720109477`), user `ubuntu` |
| SSH (22) | Chỉ từ `ssh_allowed_cidr` (IP của người dùng) |
| Public IP | Tự động gán (auto-assign), **không** dùng Elastic IP |
| Push code Forgejo | Qua HTTPS (80/443 qua nginx). **Không** mở cổng git-SSH riêng. |
| Cơ chế deploy | Jenkins (VM1) deploy sang VM2 qua **SSH** (không dùng Jenkins agent) |

## 3. Kiến trúc & cấu trúc thư mục

```
labcicd/
├── versions.tf            # required_version + required_providers (aws ~> 5.x)
├── providers.tf           # provider "aws" { region = var.region }
├── main.tf                # wire các module
├── variables.tf           # biến root
├── outputs.tf             # public IP, subnet, lệnh ssh gợi ý
├── terraform.tfvars.example
├── .gitignore             # bỏ qua .terraform/, *.tfstate, *.tfvars
├── README.md
└── modules/
    ├── network/           # data lookup default VPC + 1 subnet
    ├── keypair/           # aws_key_pair từ public key cục bộ
    ├── security_group/    # module SG tái dùng (list ingress rules)
    └── compute/           # module EC2 tái dùng (gọi 2 lần)
```

## 4. Đặc tả module

### 4.1 `modules/network`
- **Vai trò**: trả về VPC + subnet sẵn có để đặt 2 VM cùng chỗ.
- **Triển khai**: `data "aws_vpc" "default" { default = true }`; lấy subnet bằng `data "aws_subnets"` lọc theo VPC mặc định, chọn phần tử đầu (hoặc theo `availability_zone` nếu được truyền).
- **Inputs**: `availability_zone` (optional, mặc định để trống → chọn subnet đầu tiên).
- **Outputs**: `vpc_id`, `subnet_id`.

### 4.2 `modules/keypair`
- **Vai trò**: tạo key pair để SSH vào EC2.
- **Triển khai**: `aws_key_pair` với `public_key = file(var.public_key_path)`.
- **Inputs**: `key_name`, `public_key_path` (mặc định `~/.ssh/id_rsa.pub`).
- **Outputs**: `key_name`.

### 4.3 `modules/security_group` (tái dùng)
- **Vai trò**: tạo 1 security group với danh sách ingress tùy biến; egress mở tất cả.
- **Inputs**:
  - `name`, `description`, `vpc_id`
  - `ingress_rules`: list(object) — mỗi rule gồm:
    - `description` (string)
    - `from_port`, `to_port` (number)
    - `protocol` (string, mặc định `"tcp"`)
    - `cidr_blocks` (list(string), optional)
    - `source_security_group_id` (string, optional) — dùng cho SG-to-SG (deploy)
  - `tags` (map)
- **Quy ước**: mỗi rule dùng `cidr_blocks` **hoặc** `source_security_group_id` (không đồng thời). Triển khai bằng `aws_security_group` + `dynamic "ingress"`, hoặc tách `aws_vpc_security_group_ingress_rule`.
- **Outputs**: `security_group_id`.

### 4.4 `modules/compute` (tái dùng, gọi 2 lần)
- **Vai trò**: tạo 1 EC2 instance có public IP.
- **Inputs**: `name`, `ami_id`, `instance_type`, `subnet_id`, `key_name`, `security_group_ids` (list), `root_volume_size` (mặc định 20), `tags`.
- **Triển khai**: `aws_instance` với `associate_public_ip_address = true`, `root_block_device { volume_size = ... }`.
- **Outputs**: `instance_id`, `public_ip`, `private_ip`.

## 5. Security group rules

**SG VM1 (cicd-git)**

| Port | Protocol | Nguồn | Ghi chú |
|---|---|---|---|
| 22 | tcp | `ssh_allowed_cidr` | SSH quản trị |
| 80 | tcp | 0.0.0.0/0 | nginx HTTP |
| 443 | tcp | 0.0.0.0/0 | nginx HTTPS (push Forgejo qua HTTPS) |
| 8080 | tcp | `ssh_allowed_cidr` | Jenkins UI |
| 3000 | tcp | `ssh_allowed_cidr` | Forgejo UI |

**SG VM2 (web app)**

| Port | Protocol | Nguồn | Ghi chú |
|---|---|---|---|
| 22 | tcp | `ssh_allowed_cidr` **và** SG VM1 | SSH quản trị + kênh deploy Jenkins |
| 80 | tcp | 0.0.0.0/0 | web app HTTP |
| 443 | tcp | 0.0.0.0/0 | web app HTTPS |
| `web_app_port` | tcp | 0.0.0.0/0 | cổng app tùy chọn (mặc định 8000) |

Egress: cho phép tất cả (cả 2 SG).

Phụ thuộc: SG VM1 tạo trước, SG VM2 tham chiếu `source_security_group_id = SG VM1` (một chiều, không vòng).

## 6. Biến root (`variables.tf`)

| Biến | Kiểu | Mặc định | Mô tả |
|---|---|---|---|
| `region` | string | `us-east-1` | AWS region |
| `project` | string | `labcicd` | prefix tên & tag |
| `public_key_path` | string | `~/.ssh/id_rsa.pub` | public key cho key pair |
| `ssh_allowed_cidr` | string | (bắt buộc) | CIDR được phép SSH / truy cập UI |
| `vm1_instance_type` | string | `t3.medium` | Jenkins+Forgejo+nginx cần RAM |
| `vm2_instance_type` | string | `t3.small` | web app |
| `web_app_port` | number | `8000` | cổng app công khai trên VM2 |
| `root_volume_size` | number | `20` | dung lượng đĩa gốc (GB) |
| `availability_zone` | string | `""` | chọn AZ/subnet cụ thể (optional) |

## 7. Outputs root (`outputs.tf`)

- `vm1_public_ip`, `vm2_public_ip`
- `vm1_private_ip`, `vm2_private_ip`
- `subnet_id`, `vpc_id`
- `ssh_vm1`, `ssh_vm2` — chuỗi gợi ý `ssh ubuntu@<public_ip>`

## 8. Ngoài phạm vi (YAGNI)

- Cài đặt/cấu hình Jenkins, Forgejo, nginx, web app (sẽ làm thủ công hoặc bằng công cụ khác sau).
- Elastic IP, DNS/Route53, TLS cert.
- Remote backend (S3/DynamoDB).
- Cổng git-SSH cho Forgejo, Jenkins agent / cổng JNLP.

## 9. Cách dùng

```bash
cp terraform.tfvars.example terraform.tfvars   # điền ssh_allowed_cidr
terraform init
terraform plan
terraform apply
```
