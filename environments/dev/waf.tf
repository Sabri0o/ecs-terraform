data "aws_caller_identity" "current" {}

locals {
  # name => priority and the AWS managed rule group behind it
  managed_rule_groups = {
    ip-reputation = { priority = 10, group = "AWSManagedRulesAmazonIpReputationList" }
    common        = { priority = 20, group = "AWSManagedRulesCommonRuleSet" }
    linux         = { priority = 30, group = "AWSManagedRulesLinuxRuleSet" }
  }
}

resource "aws_wafv2_web_acl" "main" {
  name        = "${var.project}-${var.environment}"
  description = "AWS managed rule groups in front of the ALB"
  scope       = "REGIONAL" # REGIONAL for an ALB; CLOUDFRONT is a different scope

  default_action {
    allow {} # anything no rule blocks is allowed
  }

  # One rule per managed rule group, generated from the map above.
  dynamic "rule" {
    for_each = local.managed_rule_groups

    content {
      name     = rule.key
      priority = rule.value.priority

      override_action {
        none {} # use the group's own actions (block); "count {}" would only observe
      }

      statement {
        managed_rule_group_statement {
          name        = rule.value.group
          vendor_name = "AWS"
        }
      }

      visibility_config {
        cloudwatch_metrics_enabled = true
        metric_name                = "${var.project}-${var.environment}-${rule.key}"
        sampled_requests_enabled   = true
      }
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "${var.project}-${var.environment}"
    sampled_requests_enabled   = true
  }
}

# Attach the ACL to the ALB.
resource "aws_wafv2_web_acl_association" "alb" {
  resource_arn = aws_lb.main.arn
  web_acl_arn  = aws_wafv2_web_acl.main.arn
}

# --- Logs --------------------------------------------------------------------
# WAF only accepts S3 buckets whose name starts with "aws-waf-logs-".
resource "aws_s3_bucket" "waf_logs" {
  bucket        = "aws-waf-logs-${var.project}-${var.environment}-${data.aws_caller_identity.current.account_id}"
  force_destroy = true # dev only: lets "terraform destroy" delete a bucket that holds logs
}

resource "aws_s3_bucket_public_access_block" "waf_logs" {
  bucket                  = aws_s3_bucket.waf_logs.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_wafv2_web_acl_logging_configuration" "main" {
  resource_arn            = aws_wafv2_web_acl.main.arn
  log_destination_configs = [aws_s3_bucket.waf_logs.arn]

  # avoids a race between the public access block and the bucket policy WAF adds
  depends_on = [aws_s3_bucket_public_access_block.waf_logs]
}