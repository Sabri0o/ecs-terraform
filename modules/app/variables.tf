variable "name" {
  type        = string
  description = "Name prefix for every resource in this module, e.g. ecs-terraform-dev-app"
}

variable "log_retention_days" {
  type        = number
  description = "How long CloudWatch keeps the container logs"
  default     = 7
}

variable "cluster_arn" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  type        = list(string)
  description = "Private subnets the tasks run in"
}

variable "alb_security_group_id" {
  type        = string
  description = "Only this security group may reach the tasks"
}

variable "image" {
  type        = string
  description = "Full image reference, e.g. <repo-url>:0.1.0"
}

variable "container_port" {
  type    = number
  default = 80 # nginx listens on 80
}

variable "cpu" {
  type    = number
  default = 256 # 0.25 vCPU
}

variable "memory" {
  type    = number
  default = 512 # MB
}

variable "desired_count" {
  type    = number
  default = 1
}