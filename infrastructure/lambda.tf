# ==================================================
# Disconnect Lambda Function
# ==================================================

resource "aws_lambda_function" "disconnect" {
  function_name = "cloud-resume-disconnect"
  description   = ""

  role = aws_iam_role.connections.arn

  runtime       = "python3.13"
  handler       = "lambda_function.lambda_handler"
  timeout       = 3
  memory_size   = 128
  architectures = ["arm64"]

  package_type = "Zip"
  filename     = "${path.module}/disconnect.zip"
  code_sha256  = filebase64sha256("${path.module}/disconnect.zip")

  # Application code deployments are managed by GitHub Actions
  lifecycle {
    ignore_changes = [
      code_sha256
    ]
  }

  environment {
    variables = {
      CONNECTIONS_TABLE = aws_dynamodb_table.connections.name
    }
  }
  tags = {
    Environment = "prod"
    ManagedBy   = "manual"
    Project     = "cloud-resume-challenge"
  }
}


# ==================================================
# Visitor Lambda Function
# ==================================================

resource "aws_lambda_function" "visitor" {
  function_name = "cloud-resume-visitor"
  description   = ""

  role = aws_iam_role.visitors.arn

  runtime       = "python3.13"
  handler       = "lambda_function.lambda_handler"
  timeout       = 3
  memory_size   = 128
  architectures = ["arm64"]

  package_type = "Zip"
  filename     = "${path.module}/visitor.zip"
  code_sha256  = filebase64sha256("${path.module}/visitor.zip")

  # Application code deployments are managed by GitHub Actions
  lifecycle {
    ignore_changes = [
      code_sha256
    ]
  }

  environment {
    variables = {
      VISITORS_TABLE    = aws_dynamodb_table.visitors.name
      COUNTER_ID        = "resume"
      CONNECTIONS_TABLE = aws_dynamodb_table.connections.name
    }
  }
  tags = {
    Environment = "prod"
    ManagedBy   = "manual"
    Project     = "cloud-resume-challenge"
  }
}


# ==================================================
# Broadcast Lambda Function
# ==================================================

resource "aws_lambda_function" "broadcast" {
  function_name = "cloud-resume-broadcast"
  description   = ""

  role = aws_iam_role.broadcast.arn

  runtime       = "python3.13"
  handler       = "lambda_function.lambda_handler"
  timeout       = 3
  memory_size   = 128
  architectures = ["arm64"]

  package_type = "Zip"
  filename     = "${path.module}/broadcast.zip"
  code_sha256  = filebase64sha256("${path.module}/broadcast.zip")

  # Application code deployments are managed by GitHub Actions
  lifecycle {
    ignore_changes = [
      code_sha256
    ]
  }

  environment {
    variables = {
      VISITORS_TABLE    = aws_dynamodb_table.visitors.name
      COUNTER_ID        = "resume"
      CONNECTIONS_TABLE = aws_dynamodb_table.connections.name
      WEBSOCKET_ENDPOINT = replace(aws_apigatewayv2_stage.production.invoke_url, "wss://", "https://"
      )
    }
  }
  tags = {
    Environment = "prod"
    ManagedBy   = "manual"
    Project     = "cloud-resume-challenge"
  }
}


# ==================================================
# Connect Lambda Function
# ==================================================

resource "aws_lambda_function" "connect" {
  function_name = "cloud-resume-connect"
  description   = ""

  role = aws_iam_role.connections.arn

  runtime       = "python3.13"
  handler       = "lambda_function.lambda_handler"
  timeout       = 3
  memory_size   = 128
  architectures = ["arm64"]

  package_type = "Zip"
  filename     = "${path.module}/connect.zip"
  code_sha256  = filebase64sha256("${path.module}/connect.zip")

  # Application code deployments are managed by GitHub Actions
  lifecycle {
    ignore_changes = [
      code_sha256
    ]
  }

  environment {
    variables = {
      CONNECTIONS_TABLE = aws_dynamodb_table.connections.name
      CONNECTION_TTL    = "7200"
    }
  }
  tags = {
    Environment = "prod"
    ManagedBy   = "manual"
    Project     = "cloud-resume-challenge"
  }
}

