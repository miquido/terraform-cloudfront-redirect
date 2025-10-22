locals {
  function_name = "${var.project}-${var.environment}-redirect-${var.name}"
}

resource "aws_lambda_function" "redirect" {
  provider = aws.us-east-1  # Lambda@Edge must be in us-east-1
  filename         = data.archive_file.lambda_edge_redirect.output_path
  function_name    = local.function_name
  role             = aws_iam_role.lambda_edge_redirect.arn
  handler          = "index.handler"
  source_code_hash = data.archive_file.lambda_edge_redirect.output_base64sha256
  runtime          = "nodejs22.x"
  publish = true  # Required for Lambda@Edge

  memory_size = 128
  timeout     = 5

  # Lambda@Edge limitation restrictions
  # - No environment variables
  # - Limited runtime options
  # - Limited execution time
}

data "archive_file" "lambda_edge_redirect" {
  type        = "zip"
  output_path = "${path.module}/lambda_edge_redirect.zip"

  source {
    content  = <<EOF
exports.handler = async (event) => {
  const request = event.Records[0].cf.request;
  const host = request.headers.host[0].value;
  const uri = request.uri;

  // Build the redirect URL (preserve path if needed)
  const redirectUrl = '${var.redirect_to}' + (uri === '/' ? '' : uri);

  return {
    status: '301',
    statusDescription: 'Moved Permanently',
    headers: {
      'location': [{
        key: 'Location',
        value: redirectUrl
      }],
      'cache-control': [{
        key: 'Cache-Control',
        value: 'max-age=2678400'
      }]
    }
  };
};
EOF
    filename = "index.js"
  }
}

# resource "aws_iam_role" "lambda_edge_redirect" {
#   name = local.function_name
#
#   assume_role_policy = jsonencode({
#     Version = "2012-10-17"
#     Statement = [
#       {
#         Action = "sts:AssumeRole"
#         Effect = "Allow"
#         Principal = {
#           Service = [
#             "lambda.amazonaws.com",
#             "edgelambda.amazonaws.com"
#           ]
#         }
#       }
#     ]
#   })
# }

resource "aws_iam_role" "lambda_edge_redirect" {
  name               = local.function_name
  description        = "Role used for lambda function ${local.function_name}"
  assume_role_policy = data.aws_iam_policy_document.lambda_edge_redirect.json
}

resource "aws_iam_role_policy" "lambda_edge_redirect" {
  name   = local.function_name
  policy = data.aws_iam_policy_document.lambda_edge_redirect_permissions.json
  role   = aws_iam_role.lambda_edge_redirect.id
}

data "aws_iam_policy_document" "lambda_edge_redirect" {
  statement {
    actions = ["sts:AssumeRole"]
    effect  = "Allow"

    principals {
      type        = "Service"
      identifiers = [
        "lambda.amazonaws.com",
        "edgelambda.amazonaws.com"
      ]
    }
  }
}

data "aws_iam_policy_document" "lambda_edge_redirect_permissions" {
  statement {
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents"
    ]

    resources = [
      "${aws_cloudwatch_log_group.notifications_formatter.arn}*"
    ]
  }
}

# resource "aws_iam_role_policy" "lambda_edge_redirect" {
#   name = local.function_name
#   role = aws_iam_role.lambda_edge_redirect.id
#
#   policy = jsonencode({
#     Version = "2012-10-17"
#     Statement = [
#       {
#         Action = [
#           "logs:CreateLogStream",
#           "logs:PutLogEvents"
#         ]
#         Effect   = "Allow"
#         Resource = "arn:aws:logs:*:*:*"
#       }
#     ]
#   })
# }

resource "aws_cloudwatch_log_group" "notifications_formatter" {
  name              = "/aws/lambda/${local.function_name}"
  retention_in_days = var.log_retention
}
