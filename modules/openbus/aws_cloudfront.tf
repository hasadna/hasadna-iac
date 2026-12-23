resource "aws_cloudfront_origin_access_control" "openbus_stride_public" {
  name                              = aws_s3_bucket.openbus_stride_public.bucket
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# Flat-rate plans require a dedicated CloudFront web ACL in us-east-1.
resource "aws_wafv2_web_acl" "openbus_stride_public" {
  region = "us-east-1"
  name   = aws_s3_bucket.openbus_stride_public.bucket
  scope  = "CLOUDFRONT"

  default_action {
    allow {}
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = aws_s3_bucket.openbus_stride_public.bucket
    sampled_requests_enabled   = false
  }
}

resource "aws_cloudfront_distribution" "openbus_stride_public" {
  comment         = "OpenBus Stride public downloads"
  enabled         = true
  is_ipv6_enabled = true
  web_acl_id      = aws_wafv2_web_acl.openbus_stride_public.arn

  origin {
    origin_id                = aws_s3_bucket.openbus_stride_public.id
    domain_name              = aws_s3_bucket.openbus_stride_public.bucket_regional_domain_name
    origin_access_control_id = aws_cloudfront_origin_access_control.openbus_stride_public.id
  }

  default_cache_behavior {
    target_origin_id       = aws_s3_bucket.openbus_stride_public.id
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    cache_policy_id        = "658327ea-f89d-4fab-a63d-7e88639e58f6" # AWS managed CachingOptimized
    compress               = true
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }
}

resource "aws_pricingplanmanager_subscription" "openbus_stride_public" {
  plan_family   = "CloudFront"
  plan_tier     = "PRO"
  approval_mode = "IMMEDIATE"
  resource_arns = [
    aws_cloudfront_distribution.openbus_stride_public.arn,
    aws_wafv2_web_acl.openbus_stride_public.arn,
  ]
}

output "stride_public_cloudfront_url" {
  value = "https://${aws_cloudfront_distribution.openbus_stride_public.domain_name}"
}
