locals {
  stride_index_key  = "index.html"
  stride_index_file = "${path.module}/${local.stride_index_key}"
  stride_index_arn  = "${aws_s3_bucket.openbus_stride_public.arn}/${local.stride_index_key}"
}

resource "aws_s3_object" "openbus_stride_index" {
  bucket        = aws_s3_bucket.openbus_stride_public.id
  key           = local.stride_index_key
  source        = local.stride_index_file
  source_hash   = filesha256(local.stride_index_file)
  content_type  = "text/html; charset=utf-8"
  cache_control = "public, max-age=300"

  # The provider calls HeadObject immediately after uploading the page.
  depends_on = [aws_s3_bucket_policy.openbus_stride_public]
}
