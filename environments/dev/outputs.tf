output "vpc_id" {
  value = data.aws_vpc.main.id
}

output "private_subnet_ids" {
  value = data.aws_subnets.private.ids
}

output "public_subnet_ids" {
  value = data.aws_subnets.public.ids
}

output "alb_dns_name" {
  value = aws_lb.main.dns_name
}

output "nat_public_ip" {
  value = aws_eip.nat.public_ip
}

output "ecs_cluster_name" {
  value = aws_ecs_cluster.main.name
}

output "target_group_arn" {
  value = module.app.target_group_arn
}

output "waf_log_bucket" {
  value = aws_s3_bucket.waf_logs.bucket
}