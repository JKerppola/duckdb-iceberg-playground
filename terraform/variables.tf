variable "aws_region" {
  type    = string
  default = "eu-central-1"
}

variable "project_name" {
  type    = string
  default = "example"
}

variable "lambda_name" {
  type    = string
  default = "example-lambda"
}

variable "s3_trigger_bucket" {
  type    = string
  default = ""
}
