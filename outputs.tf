output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "subnet_id" {
  description = "Shared public subnet ID"
  value       = module.subnet.subnet_id
}

output "vm1_public_ip" {
  description = "Public IP of VM1 (Jenkins/Forgejo/nginx)"
  value       = module.vm1.public_ip
}

output "vm2_public_ip" {
  description = "Public IP of VM2 (web app)"
  value       = module.vm2.public_ip
}

output "vm1_private_ip" {
  description = "Private IP of VM1"
  value       = module.vm1.private_ip
}

output "vm2_private_ip" {
  description = "Private IP of VM2"
  value       = module.vm2.private_ip
}

output "ssh_vm1" {
  description = "SSH command for VM1"
  value       = "ssh ubuntu@${module.vm1.public_ip}"
}

output "ssh_vm2" {
  description = "SSH command for VM2"
  value       = "ssh ubuntu@${module.vm2.public_ip}"
}
