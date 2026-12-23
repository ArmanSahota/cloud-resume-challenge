locals {
  website_origin_id = "arman-cloud-resume-prod.s3.us-west-2.amazonaws.com-mxo94i5c0pu"

}

# Origin Access Control
resource "aws_cloudfront_origin_access_control" "website" {
  name                              = "oac-arman-cloud-resume-prod.s3.us-west-2.amazonaws.c-mxo96ulvbcj"
  description                       = "Created by CloudFront"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# CloudFront distribution
resource "aws_cloudfront_distribution" "website" {
  enabled             = true
  is_ipv6_enabled     = true
  comment             = "AWS Cloud Resume Challenge portfolio"
  default_root_object = "index.html"
  price_class         = "PriceClass_100"
  http_version        = "http2and3"

  aliases = ["armansahota.com", "www.armansahota.com"]

  # Origin configuration
  origin {
    domain_name              = aws_s3_bucket.website.bucket_regional_domain_name
    origin_id                = local.website_origin_id
    origin_access_control_id = aws_cloudfront_origin_access_control.website.id

    connection_attempts = 3
    connection_timeout  = 10
  }

  # Caching and request behavior
  default_cache_behavior {
    target_origin_id       = local.website_origin_id
    viewer_protocol_policy = "redirect-to-https"

    allowed_methods = ["GET", "HEAD"]
    cached_methods  = ["GET", "HEAD"]

    compress = true

    # AWS-managed CachingOptimized policy
    cache_policy_id = "658327ea-f89d-4fab-a63d-7e88639e58f6"

    # AWS-managed SecurityHeadersPolicy
    response_headers_policy_id = "67f7725c-6f97-4210-82d7-5512b31e9d03"
  }

  # Geographic restrictions
  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  # Default CloudFront HTTPS certificate
  # Custom HTTPS certificate
  viewer_certificate {
    acm_certificate_arn      = aws_acm_certificate_validation.website.certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }

  # Prevent accidental deletion
  lifecycle {
    prevent_destroy = true
  }

  # Existing CloudFront tags
  tags = {
    Name = "arman-cloud-resume-prod"
  }
}