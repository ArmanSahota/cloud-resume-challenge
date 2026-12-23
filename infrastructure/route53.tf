resource "aws_route53_zone" "website" {
  name    = "armansahota.com"
  comment = "HostedZone created by Route53 Registrar"

  lifecycle {
    prevent_destroy = true
  }
}
# IPv4 DNS records
resource "aws_route53_record" "website_ipv4" {
  for_each = toset(["armansahota.com", "www.armansahota.com"])

  zone_id = aws_route53_zone.website.zone_id
  name    = each.value
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.website.domain_name
    zone_id                = aws_cloudfront_distribution.website.hosted_zone_id
    evaluate_target_health = false
  }
}

# IPv6 DNS records
resource "aws_route53_record" "website_ipv6" {
  for_each = toset(["armansahota.com", "www.armansahota.com"])

  zone_id = aws_route53_zone.website.zone_id
  name    = each.value
  type    = "AAAA"

  alias {
    name                   = aws_cloudfront_distribution.website.domain_name
    zone_id                = aws_cloudfront_distribution.website.hosted_zone_id
    evaluate_target_health = false
  }
}