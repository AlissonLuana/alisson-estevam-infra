output "booking_endpoint" {
  value       = "${aws_apigatewayv2_stage.default.invoke_url}/bookings"
  description = "POST endpoint used by the landing page"
}

output "dynamodb_table" { value = aws_dynamodb_table.bookings.name }
output "lambda_function" { value = aws_lambda_function.booking.function_name }
