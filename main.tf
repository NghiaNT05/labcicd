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

module "vpc" {
  source     = "./modules/vpc"
  name       = "${var.project}-vpc"
  cidr_block = var.vpc_cidr
}

module "igw" {
  source = "./modules/igw"
  name   = "${var.project}-igw"
  vpc_id = module.vpc.vpc_id
}

module "subnet" {
  source            = "./modules/subnet"
  name              = "${var.project}-public-subnet"
  vpc_id            = module.vpc.vpc_id
  cidr_block        = var.subnet_cidr
  availability_zone = var.availability_zone
}

module "route_table" {
  source     = "./modules/route_table"
  name       = "${var.project}-public-rt"
  vpc_id     = module.vpc.vpc_id
  igw_id     = module.igw.igw_id
  subnet_ids = [module.subnet.subnet_id]
}

module "key_pair" {
  source          = "./modules/key_pair"
  key_name        = "${var.project}-key"
  public_key_path = var.public_key_path
}

module "sg_cicd" {
  source      = "./modules/security_group"
  name        = "${var.project}-cicd-sg"
  description = "VM1: Jenkins, Forgejo, nginx"
  vpc_id      = module.vpc.vpc_id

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
      description = "HTTPS (nginx, Forgejo push over HTTPS)"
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
  description = "VM2: web app"
  vpc_id      = module.vpc.vpc_id

  ingress_rules = [
    {
      description = "SSH admin"
      from_port   = 22
      to_port     = 22
      cidr_blocks = [var.ssh_allowed_cidr]
    },
    {
      description              = "SSH deploy from VM1 (Jenkins)"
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
  source             = "./modules/ec2"
  name               = "${var.project}-vm1-cicd"
  ami_id             = data.aws_ami.ubuntu.id
  instance_type      = var.vm1_instance_type
  subnet_id          = module.subnet.subnet_id
  key_name           = module.key_pair.key_name
  security_group_ids = [module.sg_cicd.security_group_id]
  root_volume_size   = var.root_volume_size
}

module "vm2" {
  source             = "./modules/ec2"
  name               = "${var.project}-vm2-webapp"
  ami_id             = data.aws_ami.ubuntu.id
  instance_type      = var.vm2_instance_type
  subnet_id          = module.subnet.subnet_id
  key_name           = module.key_pair.key_name
  security_group_ids = [module.sg_webapp.security_group_id]
  root_volume_size   = var.root_volume_size
}
