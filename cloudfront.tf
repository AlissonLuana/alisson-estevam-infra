# CloudFront usando o bucket S3 existente.
# Não cria um novo bucket, domínio, certificado ACM ou zona Route 53.
# O domínio padrão será fornecido pela AWS:
# https://dXXXXXXXXXXXXX.cloudfront.net

data "aws_s3_bucket" "site" {
  bucket = var.site_bucket_name
}

resource "aws_cloudfront_distribution" "site" {
  enabled             = true
  comment             = "Landing page Alisson Estevam"
  default_root_object = "index.html"
  price_class         = "PriceClass_100"

  origin {
    domain_name = data.aws_s3_bucket.site.website_endpoint
    origin_id   = "s3-website-${data.aws_s3_bucket.site.id}"

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "http-only"
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }

  default_cache_behavior {
    target_origin_id       = "s3-website-${data.aws_s3_bucket.site.id}"
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD", "OPTIONS"]

    forwarded_values {
      query_string = false

      cookies {
        forward = "none"
      }
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  # Sem domínio personalizado: usa o certificado padrão cloudfront.net.
  viewer_certificate {
    cloudfront_default_certificate = true
  }

  custom_error_response {
    error_code            = 404
    response_code         = 200
    response_page_path    = "/index.html"
    error_caching_min_ttl = 0
  }
}
