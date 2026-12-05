variable "project" {
  type    = string
  default = "ecs-terraform"
}

variable "region" {
  type    = string
  default = "eu-west-1"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "github_repository" {
  type        = string
  description = "GitHub repository (owner/name) allowed to assume the CI role"
}