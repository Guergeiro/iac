module "tunnel" {
  source      = "../../modules/cloudflare_tunnel"
  account_id  = var.account_id
  tunnel_name = var.tunnel_name
  services    = var.services
  zone_a      = var.zone_a
  tags        = var.tags
}

# 1. Fetch the raw Gist content at plan/apply time
data "http" "lambda_gist" {
  url = "https://gist.githubusercontent.com/matt2005/744b5ef548cc13d88d0569eea65f5e5b/raw"
}

# 2. Materialize the downloaded script locally so archive_file can zip it
resource "local_file" "lambda_source" {
  content  = data.http.lambda_gist.response_body
  filename = "${path.module}/lambda_function.py"
}

# 3. Package into a Lambda-compatible ZIP
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = local_file.lambda_source.filename
  output_path = "${path.module}/lambda_function.zip"

  depends_on = [local_file.lambda_source]
}

data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "lambda_role" {
  name               = "homeassistant-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json
}

resource "aws_iam_role_policy_attachment" "lambda_basic_logs" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

locals {
  regions = toset(["us-east-1", "eu-west-1"])
}

resource "aws_lambda_function" "homeassistant" {
  for_each = local.regions
  region   = each.key

  function_name = "HomeAssistant"

  role    = aws_iam_role.lambda_role.arn
  handler = "lambda_function.lambda_handler"

  filename    = data.archive_file.lambda_zip.output_path
  code_sha256 = data.archive_file.lambda_zip.output_base64sha256

  runtime       = "python3.14"
  architectures = ["arm64"]

  environment {
    variables = {
      BASE_URL = "https://homeassistant.${var.zone_a.domain}"
    }
  }
}

resource "aws_lambda_permission" "lambda_permission" {
  for_each           = local.regions
  region             = each.key
  statement_id       = "AllowAlexaInvoke"
  action             = "lambda:InvokeFunction"
  function_name      = aws_lambda_function.homeassistant[each.key].function_name
  principal          = "alexa-connectedhome.amazon.com"
  event_source_token = var.homeassistant_event_source_token
}
