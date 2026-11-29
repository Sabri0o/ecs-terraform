module "app" {
  source = "../../modules/app"

  name = "${var.project}-${var.environment}-app"   # ecs-terraform-dev-app
}