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
