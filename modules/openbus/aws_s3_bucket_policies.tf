resource "aws_s3_bucket_policy" "openbus_stride_public" {
  bucket = aws_s3_bucket.openbus_stride_public.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowCloudFrontRead"
        Effect    = "Allow"
        Principal = { Service = "cloudfront.amazonaws.com" }
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.openbus_stride_public.arn}/*"
        Condition = {
          ArnEquals = { "AWS:SourceArn" = aws_cloudfront_distribution.openbus_stride_public.arn }
        }
      },
      {
        # Without it S3 answers 403 for a key that does not exist, and a client
        # cannot tell a missing file from a forbidden one. CloudFront forwards
        # only GET and HEAD of an object, so this lists nothing to anyone.
        Sid       = "AllowCloudFrontNotFound"
        Effect    = "Allow"
        Principal = { Service = "cloudfront.amazonaws.com" }
        Action    = "s3:ListBucket"
        Resource  = aws_s3_bucket.openbus_stride_public.arn
        Condition = {
          ArnEquals = { "AWS:SourceArn" = aws_cloudfront_distribution.openbus_stride_public.arn }
        }
      },
      {
        # Terraform needs s3:GetObject for HeadObject on the index only.
        Sid         = "DenyDirectObjectReads"
        Effect      = "Deny"
        Principal   = "*"
        Action      = ["s3:GetObject", "s3:GetObjectVersion"]
        NotResource = local.stride_index_arn
        Condition = {
          ArnNotEquals = { "AWS:SourceArn" = aws_cloudfront_distribution.openbus_stride_public.arn }
        }
      },
      {
        # Require signed headers for direct IAM reads, blocking presigned URLs.
        Sid       = "DenyIndexReadsWithoutSignedHeaders"
        Effect    = "Deny"
        Principal = "*"
        Action    = ["s3:GetObject", "s3:GetObjectVersion"]
        Resource  = local.stride_index_arn
        Condition = {
          ArnNotEquals    = { "AWS:SourceArn" = aws_cloudfront_distribution.openbus_stride_public.arn }
          StringNotEquals = { "s3:authType" = "REST-HEADER" }
        }
      },
    ]
  })

  depends_on = [aws_pricingplanmanager_subscription.openbus_stride_public]
}

resource "aws_s3_bucket_public_access_block" "openbus_stride_public" {
  bucket                  = aws_s3_bucket.openbus_stride_public.id
  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true

  depends_on = [aws_s3_bucket_policy.openbus_stride_public]
}

resource "aws_s3_bucket_policy" "s3_obus_hasadna_org_il" {
    bucket = aws_s3_bucket.s3_obus_hasadna_org_il.id
    policy = "{\"Version\":\"2012-10-17\",\"Id\":\"Policy1530550905692\",\"Statement\":[{\"Sid\":\"Stmt1530550887240\",\"Effect\":\"Allow\",\"Principal\":{\"AWS\":\"*\"},\"Action\":\"s3:GetObject\",\"Resource\":\"arn:aws:s3:::s3.obus.hasadna.org.il/*\"}]}"
}
