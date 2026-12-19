
# Retrieve information about our existing WebSocket API
data "aws_apigatewayv2_api" "websocket" {
  api_id = "fzjomrzhgk"
}

# Customer-managed permissions policy
resource "aws_iam_policy" "visitors" {
  name        = "cloud-resume-visitor-policy"
  path        = "/"
  description = "Allows Lambda to read and update the visitor counter in DynamoDB."

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "ManageVisitorCount"
        Effect = "Allow"

        Action = [
          "dynamodb:GetItem",
          "dynamodb:UpdateItem"
        ]

        Resource = aws_dynamodb_table.visitors.arn
      },

      {
        Sid      = "MarkConnectionReady"
        Effect   = "Allow"
        Action   = "dynamodb:UpdateItem"
        Resource = aws_dynamodb_table.connections.arn
      }
    ]
  })

  tags = {
    Environment = "prod"
    ManagedBy   = "manual"
    Project     = "cloud-resume-challenge"
  }
}

# IAM execution role and trust policy
resource "aws_iam_role" "visitors" {
  name                 = "cloud-resume-visitor-role"
  description          = "Execution role for the visitor counter Lambda function."
  path                 = "/"
  max_session_duration = 3600

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "lambda.amazonaws.com"
        }

        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Project     = "cloud-resume-challenge"
    Enviornment = "prod"
    ManagedBy   = "manual"
  }
}

# Custom permissions policy attachment
resource "aws_iam_role_policy_attachment" "visitors_permissions" {
  role       = aws_iam_role.visitors.name
  policy_arn = aws_iam_policy.visitors.arn
}

# AWS-managed CloudWatch logging policy attachment
resource "aws_iam_role_policy_attachment" "visitors_logging" {
  role       = aws_iam_role.visitors.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}










resource "aws_iam_role" "connections" {
  name                 = "cloud-resume-connections-role"
  path                 = "/"
  description          = "Execution role for WebSocket connection management Lambda functions."
  max_session_duration = 3600
  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect    = "Allow"
        Principal = { Service = "lambda.amazonaws.com" }

        Action = "sts:AssumeRole"
      },
    ]
  })

  tags = {
    Environment = "prod"
    ManagedBy   = "manual"
    Project     = "cloud-resume-challenge"
  }
}




resource "aws_iam_policy" "connections" {
  name        = "cloud-resume-connections-policy"
  path        = "/"
  description = "Allows Lambda to register and remove WebSocket connections in DynamoDB."

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "ManageWebSocketConnections"
        Effect = "Allow"

        Action = [
          "dynamodb:PutItem",
          "dynamodb:DeleteItem"
        ]

        Resource = aws_dynamodb_table.connections.arn
      }
    ]
  })

  tags = {
    Environment = "prod"
    ManagedBy   = "manual"
    Project     = "cloud-resume-challenge"
  }
}
# Custom permissions policy attachment
resource "aws_iam_role_policy_attachment" "connections_permissions" {
  role       = aws_iam_role.connections.name
  policy_arn = aws_iam_policy.connections.arn
}

# AWS-managed CloudWatch logging policy attachment
resource "aws_iam_role_policy_attachment" "connections_logging" {
  role       = aws_iam_role.connections.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}



resource "aws_iam_role" "broadcast" {
  name                 = "cloud-resume-broadcast-role"
  path                 = "/"
  description          = "Execution role for broadcasting real-time visitor counts."
  max_session_duration = 3600
  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect    = "Allow"
        Principal = { Service = "lambda.amazonaws.com" }

        Action = "sts:AssumeRole"
      },
    ]
  })

  tags = {
    Environment = "prod"
    ManagedBy   = "manual"
    Project     = "cloud-resume-challenge"
  }
}


resource "aws_iam_policy" "broadcast" {
  name        = "cloud-resume-broadcast-policy"
  path        = "/"
  description = "Allows Lambda to process visitor stream events and manage broadcast connections."

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        "Sid"      = "ReadVisitorCount",
        "Effect"   = "Allow",
        "Action"   = "dynamodb:GetItem",
        "Resource" = aws_dynamodb_table.visitors.arn
      },
      {
        Sid    = "ListStreams"
        Effect = "Allow"

        Action = [
          "dynamodb:ListStreams"
        ]

        Resource = "*"
      },
      {
        Sid    = "ManageBroadcastConnections"
        Effect = "Allow"

        Action = [
          "dynamodb:Scan",
          "dynamodb:DeleteItem"
        ]

        Resource = aws_dynamodb_table.connections.arn
      },
      {
        Sid    = "ReadDynamoDBStreams"
        Effect = "Allow"

        Action = [
          "dynamodb:DescribeStream",
          "dynamodb:GetRecords",
          "dynamodb:GetShardIterator"
        ]

        Resource = ["${aws_dynamodb_table.visitors.arn}/stream/*", "${aws_dynamodb_table.connections.arn}/stream/*"]
      },
      {
        Sid    = "SendWebSocketMessages"
        Effect = "Allow"

        Action = [
          "execute-api:ManageConnections"
        ]

        Resource = [
          "${data.aws_apigatewayv2_api.websocket.execution_arn}/prod/POST/@connections",
          "${data.aws_apigatewayv2_api.websocket.execution_arn}/prod/POST/@connections/*"
        ]
      }

    ]
  })

  tags = {
    Environment = "prod"
    ManagedBy   = "manual"
    Project     = "cloud-resume-challenge"
  }
}


# Custom permissions policy attachment
resource "aws_iam_role_policy_attachment" "broadcast_permissions" {
  role       = aws_iam_role.broadcast.name
  policy_arn = aws_iam_policy.broadcast.arn
}

# AWS-managed CloudWatch logging policy attachment
resource "aws_iam_role_policy_attachment" "broadcast_logging" {
  role       = aws_iam_role.broadcast.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}
