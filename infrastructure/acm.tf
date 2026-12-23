# Request a public HTTPS certificate
resource "aws_acm_certificate" "website" {
  provider = aws.us_east_1

  domain_name               = "armansahota.com"
  subject_alternative_names = ["www.armansahota.com"]
  validation_method         = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

# Prove domain ownership through Route 53
resource "aws_route53_record" "certificate_validation" {
  for_each = {
    for dvo in aws_acm_certificate.website.domain_validation_options :
    dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  zone_id = aws_route53_zone.website.zone_id
  name    = each.value.name
  type    = each.value.type
  records = [each.value.record]
  ttl     = 60
}

# Wait until ACM successfully validates the certificate
resource "aws_acm_certificate_validation" "website" {
  provider = aws.us_east_1

  certificate_arn = aws_acm_certificate.website.arn

  validation_record_fqdns = [
    for record in aws_route53_record.certificate_validation :
    record.fqdn
  ]
}