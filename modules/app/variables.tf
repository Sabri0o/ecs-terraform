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

variable "listener_arn" {
  type        = string
  description = "ALB listener that the routing rule is attached to"
}

variable "host_header" {
  type        = string
  description = "Requests with this Host header are forwarded to the service"
}

variable "listener_rule_priority" {
  type    = number
  default = 100
}

variable "health_check_path" {
  type    = string
  default = "/"
}

variable "min_capacity" {
  type    = number
  default = 1
}

variable "max_capacity" {
  type    = number
  default = 3
}

variable "target_utilization" {
  type        = number
  default     = 80
  description = "Average CPU and memory percentage the autoscaler tries to hold"
}

variable "secret_arn" {
  type        = string
  description = "Secret the application may read at runtime"
}