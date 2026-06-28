output "vpc_id" {
  description = "ID của default VPC"
  value       = data.aws_vpc.default.id
}

output "subnet_id" {
  description = "Subnet được chọn (cả 2 VM dùng chung)"
  value       = tolist(data.aws_subnets.default.ids)[0]
}
