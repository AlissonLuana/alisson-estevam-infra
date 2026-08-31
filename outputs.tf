output "booking_endpoint" {
  value       = "${aws_apigatewayv2_stage.default.invoke_url}/bookings"
  description = "POST endpoint used by the landing page"
}

output "dynamodb_table" { value = aws_dynamodb_table.bookings.name }
output "lambda_function" { value = aws_lambda_function.booking.function_name }

output "cloudfront_distribution_id" {
  value       = aws_cloudfront_distribution.site.id
  description = "ID usado para invalidar o cache após o deploy"
}

output "cloudfront_domain_name" {
  value       = aws_cloudfront_distribution.site.domain_name
  description = "URL HTTPS fornecida pela AWS para o site"
}
