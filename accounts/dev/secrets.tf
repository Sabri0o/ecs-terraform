resource "aws_secretsmanager_secret" "app" {
  name                    = "${var.project}/dev/app"
  description             = "Application secrets (value is set outside Terraform)"
  recovery_window_in_days = 0 # dev only: delete immediately. Production keeps the 30-day default.
}