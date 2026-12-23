locals {
  stride_public_hostname = "open-bus-data.${var.cloudflare_zone_hasadna_org_il.name}"
  stride_dns_validation  = one(aws_acm_certificate.openbus_stride_public.domain_validation_options)
}

# CloudFront requires viewer certificates in us-east-1.
resource "aws_acm_certificate" "openbus_stride_public" {
  region            = "us-east-1"
  domain_name       = local.stride_public_hostname
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

# Keep this record in DNS so ACM can renew the certificate.
resource "cloudflare_dns_record" "openbus_stride_public_validation" {
  zone_id = var.cloudflare_zone_hasadna_org_il.zone_id
  name    = trimsuffix(local.stride_dns_validation.resource_record_name, ".")
  type    = "CNAME"
  content = trimsuffix(local.stride_dns_validation.resource_record_value, ".")
  proxied = false
  ttl     = 1
}

resource "aws_acm_certificate_validation" "openbus_stride_public" {
  region                  = aws_acm_certificate.openbus_stride_public.region
  certificate_arn         = aws_acm_certificate.openbus_stride_public.arn
  validation_record_fqdns = [cloudflare_dns_record.openbus_stride_public_validation.name]
}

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
  comment             = "OpenBus Stride public downloads"
  enabled             = true
  is_ipv6_enabled     = true
  aliases             = [local.stride_public_hostname]
  default_root_object = local.stride_index_key
  web_acl_id          = aws_wafv2_web_acl.openbus_stride_public.arn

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
    acm_certificate_arn      = aws_acm_certificate_validation.openbus_stride_public.certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2025"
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

resource "cloudflare_dns_record" "openbus_stride_public" {
  zone_id = var.cloudflare_zone_hasadna_org_il.zone_id
  name    = local.stride_public_hostname
  type    = "CNAME"
  content = aws_cloudfront_distribution.openbus_stride_public.domain_name
  proxied = false
  ttl     = 1
}

output "stride_public_url" {
  value = "https://${cloudflare_dns_record.openbus_stride_public.name}"
}

output "stride_public_cloudfront_url" {
  value = "https://${aws_cloudfront_distribution.openbus_stride_public.domain_name}"
}
