# ==================================================
# WebSocket API Gateway
# ==================================================

resource "aws_apigatewayv2_api" "websocket" {
  name                         = "cloud-resume-websocket"
  protocol_type                = "WEBSOCKET"
  route_selection_expression   = "$request.body.action"
  api_key_selection_expression = "$request.header.x-api-key"
  disable_execute_api_endpoint = false
  ip_address_type              = "dualstack"
}


# ==================================================
# Connect Integration
# ==================================================

resource "aws_apigatewayv2_integration" "connect" {
  api_id = aws_apigatewayv2_api.websocket.id

  integration_type   = "AWS_PROXY"
  integration_method = "POST"
  integration_uri    = aws_lambda_function.connect.invoke_arn

  connection_type        = "INTERNET"
  passthrough_behavior   = "WHEN_NO_MATCH"
  payload_format_version = "1.0"
  timeout_milliseconds   = 29000
}


# ==================================================
# Disconnect Integration
# ==================================================

resource "aws_apigatewayv2_integration" "disconnect" {
  api_id = aws_apigatewayv2_api.websocket.id

  integration_type   = "AWS_PROXY"
  integration_method = "POST"
  integration_uri    = aws_lambda_function.disconnect.invoke_arn

  connection_type        = "INTERNET"
  passthrough_behavior   = "WHEN_NO_MATCH"
  payload_format_version = "1.0"
  timeout_milliseconds   = 29000
}


# ==================================================
# Visit Integration
# ==================================================

resource "aws_apigatewayv2_integration" "visit" {
  api_id = aws_apigatewayv2_api.websocket.id

  integration_type   = "AWS_PROXY"
  integration_method = "POST"
  integration_uri    = aws_lambda_function.visitor.invoke_arn

  connection_type        = "INTERNET"
  passthrough_behavior   = "WHEN_NO_MATCH"
  payload_format_version = "1.0"
  timeout_milliseconds   = 29000
}


# ==================================================
# Get Count Integration
# ==================================================

resource "aws_apigatewayv2_integration" "get_count" {
  api_id = aws_apigatewayv2_api.websocket.id

  integration_type   = "AWS_PROXY"
  integration_method = "POST"
  integration_uri    = aws_lambda_function.visitor.invoke_arn

  connection_type        = "INTERNET"
  passthrough_behavior   = "WHEN_NO_MATCH"
  payload_format_version = "1.0"
  timeout_milliseconds   = 29000
}


# ==================================================
# Default Integration
# ==================================================

resource "aws_apigatewayv2_integration" "default" {
  api_id = aws_apigatewayv2_api.websocket.id

  integration_type   = "AWS_PROXY"
  integration_method = "POST"
  integration_uri    = aws_lambda_function.visitor.invoke_arn

  connection_type        = "INTERNET"
  passthrough_behavior   = "WHEN_NO_MATCH"
  payload_format_version = "1.0"
  timeout_milliseconds   = 29000
}

resource "aws_apigatewayv2_route" "connect" {
  api_id = aws_apigatewayv2_api.websocket.id

  route_key          = "$connect"
  authorization_type = "NONE"
  api_key_required   = false

  target = "integrations/${aws_apigatewayv2_integration.connect.id}"
}

resource "aws_apigatewayv2_route" "disconnect" {
  api_id = aws_apigatewayv2_api.websocket.id

  route_key          = "$disconnect"
  authorization_type = "NONE"
  api_key_required   = false

  target = "integrations/${aws_apigatewayv2_integration.disconnect.id}"
}


resource "aws_apigatewayv2_route" "visit" {
  api_id = aws_apigatewayv2_api.websocket.id

  route_key                           = "visit"
  authorization_type                  = "NONE"
  api_key_required                    = false
  route_response_selection_expression = "$default"

  target = "integrations/${aws_apigatewayv2_integration.visit.id}"
}


resource "aws_apigatewayv2_route" "get_count" {
  api_id = aws_apigatewayv2_api.websocket.id

  route_key                           = "getCount"
  authorization_type                  = "NONE"
  api_key_required                    = false
  route_response_selection_expression = "$default"
  target                              = "integrations/${aws_apigatewayv2_integration.get_count.id}"
}

resource "aws_apigatewayv2_route" "default" {
  api_id = aws_apigatewayv2_api.websocket.id

  route_key          = "$default"
  authorization_type = "NONE"
  api_key_required   = false

  target = "integrations/${aws_apigatewayv2_integration.default.id}"
}
resource "aws_apigatewayv2_route_response" "visit" {
  api_id             = aws_apigatewayv2_api.websocket.id
  route_id           = aws_apigatewayv2_route.visit.id
  route_response_key = "$default"
}
resource "aws_apigatewayv2_route_response" "get_count" {
  api_id             = aws_apigatewayv2_api.websocket.id
  route_id           = aws_apigatewayv2_route.get_count.id
  route_response_key = "$default"
}

# ==================================================
# WebSocket API Deployment
# ==================================================

resource "aws_apigatewayv2_deployment" "cloud-resume" {
  api_id      = aws_apigatewayv2_api.websocket.id
  description = "Initial WebSocket API deployment"

  depends_on = [
    aws_apigatewayv2_route.connect,
    aws_apigatewayv2_route.disconnect,
    aws_apigatewayv2_route.visit,
    aws_apigatewayv2_route.get_count,
    aws_apigatewayv2_route.default,
    aws_apigatewayv2_route_response.visit,
    aws_apigatewayv2_route_response.get_count
  ]

  lifecycle {
    create_before_destroy = true
  }
}


# ==================================================
# Production Stage
# ==================================================

resource "aws_apigatewayv2_stage" "production" {
  api_id        = aws_apigatewayv2_api.websocket.id
  name          = "prod"
  deployment_id = aws_apigatewayv2_deployment.cloud-resume.id

  default_route_settings {
    data_trace_enabled       = false
    detailed_metrics_enabled = false
    logging_level            = "OFF"
    throttling_burst_limit   = 10
    throttling_rate_limit    = 5
  }
}
# ==================================================
# Connect Lambda Invocation Permission
# ==================================================

resource "aws_lambda_permission" "connect" {
  statement_id  = "c6d6591e-f14f-5cf3-add8-e006562b6378"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.connect.function_name
  principal     = "apigateway.amazonaws.com"

  source_arn = "${aws_apigatewayv2_api.websocket.execution_arn}/*/${aws_apigatewayv2_route.connect.route_key}"
}


# ==================================================
# Disconnect Lambda Invocation Permission
# ==================================================

resource "aws_lambda_permission" "disconnect" {
  statement_id  = "5e74a616-a679-5813-bf5b-cb87e3d8dd2e"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.disconnect.function_name
  principal     = "apigateway.amazonaws.com"

  source_arn = "${aws_apigatewayv2_api.websocket.execution_arn}/*/${aws_apigatewayv2_route.disconnect.route_key}"
}


# ==================================================
# Visit Lambda Invocation Permission
# ==================================================

resource "aws_lambda_permission" "visit" {
  statement_id  = "3456a43a-1a29-50ba-a8b3-d80667194c98"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.visitor.function_name
  principal     = "apigateway.amazonaws.com"

  source_arn = "${aws_apigatewayv2_api.websocket.execution_arn}/*/${aws_apigatewayv2_route.visit.route_key}"
}


# ==================================================
# Get Count Lambda Invocation Permission
# ==================================================

resource "aws_lambda_permission" "get_count" {
  statement_id  = "2a775fbb-f273-5ad8-b8e6-654f75b5ce04"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.visitor.function_name
  principal     = "apigateway.amazonaws.com"

  source_arn = "${aws_apigatewayv2_api.websocket.execution_arn}/*/${aws_apigatewayv2_route.get_count.route_key}"
}


# ==================================================
# Default Lambda Invocation Permission
# ==================================================

resource "aws_lambda_permission" "default" {
  statement_id  = "afdb47f4-942f-54e7-a400-ec9c9bb6c354"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.visitor.function_name
  principal     = "apigateway.amazonaws.com"

  source_arn = "${aws_apigatewayv2_api.websocket.execution_arn}/*/${aws_apigatewayv2_route.default.route_key}"
}
