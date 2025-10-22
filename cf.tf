module "redirect" {
  source = "git::https://github.com/cloudposse/terraform-aws-cloudfront-s3-cdn.git?ref=tags/0.95.0"

  name                = "redirect-${var.name}"
  acm_certificate_arn = var.acm_certificate_arn
  namespace           = var.project
  stage               = var.environment
  aliases = var.aliases
  comment             = "Redirect to ${var.redirect_to}"

  allowed_methods = ["GET", "HEAD"]
  encryption_enabled       = true
  default_root_object      = "index.html"
  index_document           = "index.html"
  price_class              = "PriceClass_100"
  viewer_protocol_policy   = "redirect-to-https"
  origin_force_destroy     = true
  compress                 = true
  minimum_protocol_version = "TLSv1.2_2019"
  forward_query_string     = true
  forward_cookies          = "none"
  min_ttl = "2678400" //31 days
  default_ttl = "2678400" //31 days
  forward_header_values = []
  log_versioning_enabled   = true
  versioning_enabled       = true
  bucket_versioning        = "Enabled"

  lambda_function_association = [
    {
      event_type   = "viewer-request"
      include_body = false
      lambda_arn   = aws_lambda_function.redirect.qualified_arn
    }
  ]

  custom_error_response = [
    {
      error_code         = "404"
      response_code      = "200"
      error_caching_min_ttl = "2678400" //31 days
      response_page_path = "/index.html"
    },
  ]
}

resource "aws_s3_object" "redirect_html" {
  bucket                 = module.redirect.s3_bucket
  key                    = "index.html"
  content_type           = "text/html"
  content                = <<EOF
    <!DOCTYPE html>
    <html lang="en">
      <head>
        <meta charset="UTF-8" />
        <meta http-equiv="refresh" content="0; url=${var.redirect_to}/" />
        <title>Redirecting...</title>
      </head>
      <body>
        <p>If you are not redirected automatically, follow this <a href="${var.redirect_to}/">link</a>.</p>
      </body>
    </html>
  EOF
  server_side_encryption = "AES256"
}
