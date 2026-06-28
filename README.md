# labcicd — AWS IaC for a CI/CD + Web App lab

Terraform provisions a custom VPC and two EC2 instances (Ubuntu 24.04, same public
subnet, public IPs) in `us-east-1`:

- **VM1** — Jenkins + Forgejo (git) + nginx
- **VM2** — web application serving the internet

This is **infrastructure only**. Application software (Jenkins, Forgejo, nginx, the
web app) is installed afterwards by hand or another tool.

## Modules

Modules are organized by AWS infrastructure resource (one resource type per module):

```
modules/
├── vpc             aws_vpc
├── igw             aws_internet_gateway
├── subnet          aws_subnet (public)
├── route_table     aws_route_table + route + associations
├── security_group  aws_security_group (reusable, parameterized ingress)
├── key_pair        aws_key_pair
└── ec2             aws_instance (reusable)
```

The root module wires these together: it builds the VPC stack, a key pair, two
security groups, and two EC2 instances (`vpc` → `igw` → `subnet` → `route_table`,
then `ec2` ×2 in the same subnet).

## Requirements

- Terraform >= 1.5, AWS CLI configured with credentials (`aws configure`)
- An SSH public key at `~/.ssh/id_rsa.pub` (or point `public_key_path` elsewhere)

## Usage

```bash
cp terraform.tfvars.example terraform.tfvars
# set ssh_allowed_cidr = "<your IP>/32"   (curl -s ifconfig.me)

terraform init
terraform plan
terraform apply
terraform output      # public IPs and ready-to-use ssh commands
```

## Open ports

| VM  | Ports | Source |
|-----|-------|--------|
| VM1 | 22 | `ssh_allowed_cidr` |
| VM1 | 80, 443 | 0.0.0.0/0 |
| VM1 | 8080 (Jenkins), 3000 (Forgejo) | `ssh_allowed_cidr` |
| VM2 | 22 | `ssh_allowed_cidr` + VM1's security group (deploy) |
| VM2 | 80, 443, `web_app_port` | 0.0.0.0/0 |

Forgejo git push goes over HTTPS. Jenkins deploys to VM2 over SSH (port 22 is open
from VM1's security group).

## CI/CD demo

The demo application lives in its **own repository** (`../demo-app`) — that is what
Jenkins checks out and deploys. This repo provides the provisioning scripts
([`scripts/`](scripts/)) and the end-to-end walkthrough in [`DEMO.md`](DEMO.md)
(provision → configure → run pipeline → destroy).

## Teardown

```bash
terraform destroy
```
