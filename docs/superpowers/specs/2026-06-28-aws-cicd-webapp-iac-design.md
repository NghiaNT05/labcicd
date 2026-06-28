# Design: AWS IaC for a CI/CD + Web App lab

Date: 2026-06-28 (revised: modules reorganized by AWS resource type)

## 1. Goal

Use Terraform to provision AWS infrastructure: a custom VPC and **two EC2 instances
in the same public subnet, both with public IPs**.

- **VM1 — CI/Git server**: will run Jenkins, Forgejo (git server) and nginx.
- **VM2 — Web app**: will run a web application serving the internet.

Jenkins on VM1 deploys to VM2 **over SSH**.

Infrastructure only — application software is installed afterwards (not by Terraform).

## 2. Decisions

| Item | Choice |
|---|---|
| Terraform scope | Infrastructure only (VPC, IGW, subnet, route table, security group, key pair, EC2). No software install. |
| Region | `us-east-1` |
| State | Local |
| Network | **Custom VPC** (`10.0.0.0/16`) + 1 public subnet (`10.0.1.0/24`), both VMs share the subnet |
| SSH key | `aws_key_pair` from a local public key (`~/.ssh/id_rsa.pub`) |
| OS | Ubuntu 24.04 LTS (Canonical, owner `099720109477`), user `ubuntu` |
| SSH (22) | Only from `ssh_allowed_cidr` |
| Public IP | Auto-assigned (subnet `map_public_ip_on_launch = true`), no Elastic IP |
| Forgejo code push | Over HTTPS (80/443 via nginx). No dedicated git-SSH port. |
| Deploy mechanism | Jenkins (VM1) → VM2 over SSH (no Jenkins agent) |

## 3. Module organization

**Modules are organized by AWS infrastructure resource type — one resource per
module.** Application names (Jenkins, Forgejo, nginx, web app) do not appear as
module names; they are installed later.

```
labcicd/
├── versions.tf · providers.tf · main.tf · variables.tf · outputs.tf
├── terraform.tfvars.example · .gitignore · README.md
└── modules/
    ├── vpc/             # aws_vpc
    ├── igw/             # aws_internet_gateway
    ├── subnet/          # aws_subnet (public)
    ├── route_table/     # aws_route_table + aws_route + aws_route_table_association
    ├── security_group/  # aws_security_group (reusable, parameterized ingress)
    ├── key_pair/        # aws_key_pair
    └── ec2/             # aws_instance (reusable)
```

Reusable modules (`security_group`, `ec2`) are called twice from root — once per VM.

## 4. Module specs

- **vpc**: `aws_vpc` with DNS support/hostnames. In: `name`, `cidr_block`. Out: `vpc_id`, `cidr_block`.
- **igw**: `aws_internet_gateway` attached to the VPC. In: `name`, `vpc_id`. Out: `igw_id`.
- **subnet**: `aws_subnet`, `map_public_ip_on_launch = true`. In: `name`, `vpc_id`, `cidr_block`, `availability_zone`. Out: `subnet_id`.
- **route_table**: `aws_route_table` + default route `0.0.0.0/0 → igw` + associations (`for_each` over `subnet_ids`). In: `name`, `vpc_id`, `igw_id`, `subnet_ids`. Out: `route_table_id`.
- **security_group**: `aws_security_group` with `dynamic "ingress"`; each rule uses `cidr_blocks` **or** `source_security_group_id`; egress allows all. In: `name`, `description`, `vpc_id`, `ingress_rules`. Out: `security_group_id`.
- **key_pair**: `aws_key_pair` from `file(pathexpand(public_key_path))`. In: `key_name`, `public_key_path`. Out: `key_name`.
- **ec2**: `aws_instance`, `associate_public_ip_address = true`, gp3 root volume. In: `name`, `ami_id`, `instance_type`, `subnet_id`, `key_name`, `security_group_ids`, `root_volume_size`. Out: `instance_id`, `public_ip`, `private_ip`.

AMI: `data "aws_ami"` for Ubuntu 24.04 (Canonical) at the root.

## 5. Security group rules

**SG VM1 (cicd)**

| Port | Source |
|---|---|
| 22 | `ssh_allowed_cidr` |
| 80, 443 | 0.0.0.0/0 |
| 8080 (Jenkins), 3000 (Forgejo) | `ssh_allowed_cidr` |

**SG VM2 (webapp)**

| Port | Source |
|---|---|
| 22 | `ssh_allowed_cidr` **and** SG VM1 (Jenkins deploy) |
| 80, 443 | 0.0.0.0/0 |
| `web_app_port` | 0.0.0.0/0 |

Egress: allow all. SG VM1 is created first; SG VM2 references it (one direction).

## 6. Root variables

`region` (us-east-1), `project` (labcicd), `vpc_cidr` (10.0.0.0/16), `subnet_cidr`
(10.0.1.0/24), `availability_zone` (us-east-1a), `public_key_path`, `ssh_allowed_cidr`
(required), `vm1_instance_type` (t3.medium), `vm2_instance_type` (t3.small),
`web_app_port` (8000), `root_volume_size` (20).

## 7. Outputs

`vpc_id`, `subnet_id`, `vm1_public_ip`, `vm2_public_ip`, `vm1_private_ip`,
`vm2_private_ip`, `ssh_vm1`, `ssh_vm2`.

## 8. Out of scope (YAGNI)

Installing/configuring Jenkins/Forgejo/nginx/web app; Elastic IP; DNS/Route53; TLS
certs; remote backend (S3/DynamoDB); Forgejo git-SSH port; Jenkins agent / JNLP port.

## 9. Usage

```bash
cp terraform.tfvars.example terraform.tfvars   # set ssh_allowed_cidr
terraform init && terraform plan && terraform apply
```
