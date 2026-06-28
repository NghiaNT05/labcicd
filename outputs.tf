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
