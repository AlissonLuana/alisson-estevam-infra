terraform {
  required_version = ">= 1.6.0"
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.0" }
    archive = { source = "hashicorp/archive", version = "~> 2.4" }
  }
}

provider "aws" {
  region = var.aws_region
}

resource "aws_dynamodb_table" "bookings" {
  name         = var.table_name
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "bookingId"
  attribute { name = "bookingId" type = "S" }
  attribute { name = "date" type = "S" }
  attribute { name = "time" type = "S" }
  global_secondary_index {
    name            = "date-time-index"
    hash_key        = "date"
    range_key       = "time"
    projection_type = "ALL"
  }
  tags = { Project = var.project_name }
}

resource "aws_iam_role" "lambda" {
  name = "${var.project_name}-lambda-role"
  assume_role_policy = jsonencode({ Version = "2012-10-17", Statement = [{ Effect = "Allow", Principal = { Service = "lambda.amazonaws.com" }, Action = "sts:AssumeRole" }] })
}

resource "aws_sns_topic" "booking_notifications" {
  name = "${var.project_name}-notifications"
}

resource "aws_sns_topic_subscription" "booking_email" {
  topic_arn = aws_sns_topic.booking_notifications.arn
  protocol  = "email"
  endpoint  = var.notification_email
}

resource "aws_iam_role_policy" "lambda" {
  role = aws_iam_role.lambda.id
  policy = jsonencode({ Version = "2012-10-17", Statement = [
    { Effect = "Allow", Action = ["dynamodb:PutItem"], Resource = aws_dynamodb_table.bookings.arn },
    { Effect = "Allow", Action = ["dynamodb:Scan"], Resource = aws_dynamodb_table.bookings.arn },
    { Effect = "Allow", Action = ["sns:Publish"], Resource = aws_sns_topic.booking_notifications.arn },
    { Effect = "Allow", Action = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"], Resource = "*" }
  ] })
}

data "archive_file" "lambda" {
  type        = "zip"
  source_file = "${var.lambda_source_path}/index.py"
  output_path = "${path.module}/lambda.zip"
}

resource "aws_lambda_function" "booking" {
  function_name    = var.project_name
  role             = aws_iam_role.lambda.arn
  runtime          = "python3.12"
  handler          = "index.handler"
  filename         = data.archive_file.lambda.output_path
  source_code_hash = data.archive_file.lambda.output_base64sha256
  timeout          = 10
  memory_size      = 128
  environment { variables = { TABLE_NAME = aws_dynamodb_table.bookings.name, TOPIC_ARN = aws_sns_topic.booking_notifications.arn } }
}

resource "aws_apigatewayv2_api" "booking" {
  name          = "${var.project_name}-api"
  protocol_type = "HTTP"
  cors_configuration {
    allow_origins = var.cors_origins
    allow_methods = ["POST", "OPTIONS"]
    allow_headers = ["content-type"]
  }
}

resource "aws_apigatewayv2_integration" "booking" {
  api_id                 = aws_apigatewayv2_api.booking.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.booking.invoke_arn
  payload_format_version = "2.0"
}

resource "aws_apigatewayv2_route" "booking" {
  api_id    = aws_apigatewayv2_api.booking.id
  route_key = "POST /bookings"
  target    = "integrations/${aws_apigatewayv2_integration.booking.id}"
}

resource "aws_apigatewayv2_route" "availability" {
  api_id    = aws_apigatewayv2_api.booking.id
  route_key = "GET /availability"
  target    = "integrations/${aws_apigatewayv2_integration.booking.id}"
}

resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.booking.id
  name        = "$default"
  auto_deploy = true
}

resource "aws_lambda_permission" "api" {
  statement_id  = "AllowHttpApiInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.booking.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.booking.execution_arn}/*/*"
}
