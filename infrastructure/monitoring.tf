resource "aws_cloudwatch_log_group" "broadcast" {
  name                        = "/aws/lambda/${aws_lambda_function.broadcast.function_name}"
  retention_in_days           = 14
  log_group_class             = "STANDARD"
  deletion_protection_enabled = false
}
resource "aws_cloudwatch_log_group" "connect" {
  name                        = "/aws/lambda/${aws_lambda_function.connect.function_name}"
  retention_in_days           = 14
  log_group_class             = "STANDARD"
  deletion_protection_enabled = false
}
resource "aws_cloudwatch_log_group" "disconnect" {
  name                        = "/aws/lambda/${aws_lambda_function.disconnect.function_name}"
  retention_in_days           = 14
  log_group_class             = "STANDARD"
  deletion_protection_enabled = false
}
resource "aws_cloudwatch_log_group" "visitor" {
  name                        = "/aws/lambda/${aws_lambda_function.visitor.function_name}"
  retention_in_days           = 14
  log_group_class             = "STANDARD"
  deletion_protection_enabled = false
}
resource "aws_sns_topic" "alerts" {
  name           = "cloud-resume-alerts"
  tracing_config = "PassThrough"
  display_name   = ""
  tags = {
    Environment = "prod"
    ManagedBy   = "manual"
    Project     = "cloud-resume-challenge"
  }
}

# ==========================
# API Gateway Alarms
# ==========================

resource "aws_cloudwatch_metric_alarm" "api_execution_errors" {
  alarm_name        = "cloud-resume-api-execution-errors"
  alarm_description = "Detects errors encountered by API Gateway while invoking backend integrations for the production WebSocket API."
  actions_enabled   = true
  alarm_actions     = [aws_sns_topic.alerts.arn]

  metric_name = "ExecutionError"
  namespace   = "AWS/ApiGateway"
  statistic   = "Sum"

  dimensions = {
    ApiId = aws_apigatewayv2_api.websocket.id
  }

  period              = 300
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  threshold           = 3
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
}

resource "aws_cloudwatch_metric_alarm" "api_integration_errors" {
  alarm_name        = "cloud-resume-api-integration-errors"
  alarm_description = "Detects repeated errors returned by backend integrations supporting the Cloud Resume WebSocket API."
  actions_enabled   = true
  alarm_actions     = [aws_sns_topic.alerts.arn]

  metric_name = "ClientError"
  namespace   = "AWS/ApiGateway"
  statistic   = "Sum"

  dimensions = {
    ApiId = aws_apigatewayv2_api.websocket.id
  }

  period              = 300
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  threshold           = 3
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
}


# ==========================
# Lambda Alarms
# ==========================

resource "aws_cloudwatch_metric_alarm" "broadcast_errors" {
  alarm_name        = "cloud-resume-broadcast-errors"
  alarm_description = "Detects execution errors in the Broadcast Lambda responsible for processing DynamoDB Streams events, broadcasting real-time page views and active connection counts, and removing stale WebSocket connections."
  actions_enabled   = true
  alarm_actions     = [aws_sns_topic.alerts.arn]

  metric_name = "Errors"
  namespace   = "AWS/Lambda"
  statistic   = "Sum"

  dimensions = {
    FunctionName = aws_lambda_function.broadcast.function_name
  }

  period              = 300
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
}

resource "aws_cloudwatch_metric_alarm" "connect_errors" {
  alarm_name        = "cloud-resume-connect-errors"
  alarm_description = "Detects execution errors in the Connect Lambda responsible for registering new WebSocket connections in DynamoDB and assigning connection expiration timestamps."
  actions_enabled   = true
  alarm_actions     = [aws_sns_topic.alerts.arn]

  metric_name = "Errors"
  namespace   = "AWS/Lambda"
  statistic   = "Sum"

  dimensions = {
    FunctionName = aws_lambda_function.connect.function_name
  }

  period              = 300
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
}

resource "aws_cloudwatch_metric_alarm" "disconnect_errors" {
  alarm_name        = "cloud-resume-disconnect-errors"
  alarm_description = "Detects execution errors in the Disconnect Lambda responsible for removing disconnected WebSocket connections from DynamoDB."
  actions_enabled   = true
  alarm_actions     = [aws_sns_topic.alerts.arn]

  metric_name = "Errors"
  namespace   = "AWS/Lambda"
  statistic   = "Sum"

  dimensions = {
    FunctionName = aws_lambda_function.disconnect.function_name
  }

  period              = 300
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
}

resource "aws_cloudwatch_metric_alarm" "visitor_errors" {
  alarm_name        = "cloud-resume-visitor-errors"
  alarm_description = "Detects execution errors in the Visitor Lambda responsible\nfor page-view counting and WebSocket connection readiness."
  actions_enabled   = true
  alarm_actions     = [aws_sns_topic.alerts.arn]

  metric_name = "Errors"
  namespace   = "AWS/Lambda"
  statistic   = "Sum"

  dimensions = {
    FunctionName = aws_lambda_function.visitor.function_name
  }

  period              = 300
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
}


# ==========================
# DynamoDB Alarms
# ==========================

resource "aws_cloudwatch_metric_alarm" "connections_read_throttles" {
  alarm_name        = "cloud-resume-connections-read-throttles"
  alarm_description = "Detects throttled read operations on the cloud-resume-connections DynamoDB table."
  actions_enabled   = true
  alarm_actions     = [aws_sns_topic.alerts.arn]

  metric_name = "ReadThrottleEvents"
  namespace   = "AWS/DynamoDB"
  statistic   = "Sum"

  dimensions = {
    TableName = aws_dynamodb_table.connections.name
  }

  period              = 300
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"

  tags = {
    Environment = "prod"
    ManagedBy   = "manual"
    Project     = "cloud-resume-challenge"
  }

}

resource "aws_cloudwatch_metric_alarm" "connections_write_throttles" {
  alarm_name        = "cloud-resume-connections-write-throttles"
  alarm_description = "Detects throttled write operations on the cloud-resume-connections DynamoDB table."
  actions_enabled   = true
  alarm_actions     = [aws_sns_topic.alerts.arn]

  metric_name = "WriteThrottleEvents"
  namespace   = "AWS/DynamoDB"
  statistic   = "Sum"

  dimensions = {
    TableName = aws_dynamodb_table.connections.name
  }

  period              = 300
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"

  tags = {
    Environment = "prod"
    ManagedBy   = "manual"
    Project     = "cloud-resume-challenge"
  }
}

resource "aws_cloudwatch_metric_alarm" "visitors_read_throttles" {
  alarm_name        = "cloud-resume-visitors-read-throttles"
  alarm_description = "Detects throttled read operations on the cloud-resume-visitors DynamoDB table."
  actions_enabled   = true
  alarm_actions     = [aws_sns_topic.alerts.arn]

  metric_name = "ReadThrottleEvents"
  namespace   = "AWS/DynamoDB"
  statistic   = "Sum"

  dimensions = {
    TableName = aws_dynamodb_table.visitors.name
  }

  period              = 300
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
  tags = {
    Environment = "prod"
    ManagedBy   = "manual"
    Project     = "cloud-resume-challenge"
  }
}

resource "aws_cloudwatch_metric_alarm" "visitors_write_throttles" {
  alarm_name        = "cloud-resume-visitors-write-throttles"
  alarm_description = "Detects throttled write operations on the cloud-resume-visitors DynamoDB table."
  actions_enabled   = true
  alarm_actions     = [aws_sns_topic.alerts.arn]

  metric_name = "WriteThrottleEvents"
  namespace   = "AWS/DynamoDB"
  statistic   = "Sum"

  dimensions = {
    TableName = aws_dynamodb_table.visitors.name
  }

  period              = 300
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
  tags = {
    Environment = "prod"
    ManagedBy   = "manual"
    Project     = "cloud-resume-challenge"
  }
}
