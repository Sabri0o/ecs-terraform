resource "aws_ecs_cluster" "main" {
  name = "${var.project}-${var.environment}"   # ecs-terraform-dev

  setting {
    name  = "containerInsights"
    value = "disabled"   # detailed metrics are billed per metric; off for dev
  }
}