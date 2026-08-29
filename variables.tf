variable "aws_region" { type = string default = "us-east-1" }
variable "project_name" { type = string default = "alisson-estevam-booking" }
variable "table_name" { type = string default = "alisson-estevam-bookings" }
variable "cors_origins" { type = list(string) default = ["*"] }
variable "notification_email" { type = string default = "alisonestevam@gmail.com" }
variable "lambda_source_path" { type = string default = "../alisson-estevam-booking-lambda" }
