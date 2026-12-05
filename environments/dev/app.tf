module "app" {
  source = "../../modules/app"

  name                  = "${var.project}-${var.environment}-app"
  cluster_arn           = aws_ecs_cluster.main.arn
  vpc_id                = data.aws_vpc.main.id
  subnet_ids            = data.aws_subnets.private.ids
  alb_security_group_id = aws_security_group.alb.id
  image                 = "${data.aws_ecr_repository.app.repository_url}:0.1.0"

  # The NAT route must exist before tasks try to pull their image.
  depends_on = [aws_route.private_to_nat]
}