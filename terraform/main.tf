# --------------------------------------------------------
# Package the Lambda code into a zip
# --------------------------------------------------------
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../lambda"
  output_path = "${path.module}/lambda.zip"
}

# --------------------------------------------------------
# IAM Role for Lambda
# --------------------------------------------------------
resource "aws_iam_role" "lambda_role" {
  name = "${var.project_name}-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

# AWS managed basic execution policy (CloudWatch Logs)
resource "aws_iam_role_policy_attachment" "lambda_basic_execution" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# --------------------------------------------------------
# Create Lambda function
# --------------------------------------------------------
resource "aws_lambda_function" "lambda" {
  function_name = var.lambda_name
  role          = aws_iam_role.lambda_role.arn
  handler       = "handler.lambda_handler"
  runtime       = "python3.11"

  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  timeout     = 30
  memory_size = 1024

  environment {
    variables = {
      LOG_LEVEL = "INFO"
    }
  }
}

# --------------------------------------------------------
# OPTIONAL — S3 bucket trigger
# Uncomment to enable
# --------------------------------------------------------
# resource "aws_s3_bucket_notification" "lambda_trigger" {
#   bucket = var.s3_trigger_bucket
#
#   lambda_function {
#     lambda_function_arn = aws_lambda_function.lambda.arn
#     events              = ["s3:ObjectCreated:*"]
#     filter_suffix       = ".parquet"
#   }
#
#   depends_on = [
#     aws_lambda_permission.allow_s3
#   ]
# }
#
# resource "aws_lambda_permission" "allow_s3" {
#   statement_id  = "AllowS3Invoke"
#   action        = "lambda:InvokeFunction"
#   function_name = aws_lambda_function.lambda.function_name
#   principal     = "s3.amazonaws.com"
#   source_arn    = "arn:aws:s3:::${var.s3_trigger_bucket}"
# }
