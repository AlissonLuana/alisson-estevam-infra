variable "aws_region" { type = string default = "us-east-1" }
variable "project_name" { type = string default = "alisson-estevam-booking" }
variable "table_name" { type = string default = "alisson-estevam-bookings" }
variable "cors_origins" { type = list(string) default = ["*"] }
variable "notification_email" {
  type        = string
  default     = "ascii01000000@gmail.com"
  description = "E-mail que recebe as notificações de novos agendamentos"
}
variable "lambda_source_path" { type = string default = "../alisson-estevam-booking-lambda" }
variable "site_bucket_name" {
  type        = string
  default     = "alisson-estevam-lp"
  description = "Nome do bucket S3 existente que hospeda a landing page"
}
