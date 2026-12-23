
import {
  to = aws_dynamodb_table.visitors
  id = "cloud-resume-visitors"
}

import {
  to = aws_dynamodb_table.connections
  id = "cloud-resume-connections"
}

# Visitor IAM role
import {
  to = aws_iam_role.visitors
  id = "cloud-resume-visitor-role"
}

# Visitor custom permissions policy
import {
  to = aws_iam_policy.visitors
  id = "arn:aws:iam::637088271125:policy/cloud-resume-visitor-policy"
}

# Visitor custom policy attachment
import {
  to = aws_iam_role_policy_attachment.visitors_permissions
  id = "cloud-resume-visitor-role/arn:aws:iam::637088271125:policy/cloud-resume-visitor-policy"
}

# Visitor CloudWatch logging attachment
import {
  to = aws_iam_role_policy_attachment.visitors_logging
  id = "cloud-resume-visitor-role/arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}



# Broadcast IAM role
import {
  to = aws_iam_role.broadcast
  id = "cloud-resume-broadcast-role"
}

# Broadcast custom permissions policy
import {
  to = aws_iam_policy.broadcast
  id = "arn:aws:iam::637088271125:policy/cloud-resume-broadcast-policy"
}

# Broadcast custom policy attachment
import {
  to = aws_iam_role_policy_attachment.broadcast_permissions
  id = "cloud-resume-broadcast-role/arn:aws:iam::637088271125:policy/cloud-resume-broadcast-policy"
}

# Broadcast CloudWatch logging attachment
import {
  to = aws_iam_role_policy_attachment.broadcast_logging
  id = "cloud-resume-broadcast-role/arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}




# Connections IAM role
import {
  to = aws_iam_role.connections
  id = "cloud-resume-connections-role"
}

# Connections custom permissions policy
import {
  to = aws_iam_policy.connections
  id = "arn:aws:iam::637088271125:policy/cloud-resume-connections-policy"
}

# Connections custom policy attachment
import {
  to = aws_iam_role_policy_attachment.connections_permissions
  id = "cloud-resume-connections-role/arn:aws:iam::637088271125:policy/cloud-resume-connections-policy"
}

# Connections CloudWatch logging attachment
import {
  to = aws_iam_role_policy_attachment.connections_logging
  id = "cloud-resume-connections-role/arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# Connect Lambda function
import {
  to = aws_lambda_function.connect
  id = "cloud-resume-connect"
}
# Connect Lambda function
import {
  to = aws_lambda_function.visitor
  id = "cloud-resume-visitor"
}
# Connect Lambda function
import {
  to = aws_lambda_function.disconnect
  id = "cloud-resume-disconnect"
}
# Connect Lambda function
import {
  to = aws_lambda_function.broadcast
  id = "cloud-resume-broadcast"
}

#uuid for visitors 
import {
  to = aws_lambda_event_source_mapping.visitors
  id = "1899a591-31ca-4114-aed3-cae6ce290dc9"
}

#uuid for connections 
import {
  to = aws_lambda_event_source_mapping.connections
  id = "9887ca42-865a-488c-8da5-9cb59743f8e4"
}

# WebSocket API Gateway
import {
  to = aws_apigatewayv2_api.websocket
  id = "fzjomrzhgk"
}

import {
  to = aws_apigatewayv2_integration.connect
  id = "fzjomrzhgk/hurogtc"
}

import {
  to = aws_apigatewayv2_integration.disconnect
  id = "fzjomrzhgk/v45eub6"
}

import {
  to = aws_apigatewayv2_integration.visit
  id = "fzjomrzhgk/kmnrfcf"
}

import {
  to = aws_apigatewayv2_integration.get_count
  id = "fzjomrzhgk/03rpse5"
}

import {
  to = aws_apigatewayv2_integration.default
  id = "fzjomrzhgk/ovaavlm"
}

import {
  to = aws_apigatewayv2_route.connect
  id = "fzjomrzhgk/1kydcxh"
}
import {
  to = aws_apigatewayv2_route.disconnect
  id = "fzjomrzhgk/uh0ia7p"
}
import {
  to = aws_apigatewayv2_route.visit
  id = "fzjomrzhgk/j56rfoh"
}
import {
  to = aws_apigatewayv2_route.get_count
  id = "fzjomrzhgk/jip4u3i"
}
import {
  to = aws_apigatewayv2_route.default
  id = "fzjomrzhgk/kgacshl"
}
import {
  to = aws_apigatewayv2_route_response.visit
  id = "fzjomrzhgk/j56rfoh/qckrze"
}
import {
  to = aws_apigatewayv2_route_response.get_count
  id = "fzjomrzhgk/jip4u3i/16saxx"
}

import {
  to = aws_apigatewayv2_deployment.cloud-resume
  id = "fzjomrzhgk/e9x89m"
}

import {
  to = aws_apigatewayv2_stage.production
  id = "fzjomrzhgk/prod"
}

# Lambda invocation permissions

import {
  to = aws_lambda_permission.connect
  id = "cloud-resume-connect/c6d6591e-f14f-5cf3-add8-e006562b6378"
}

import {
  to = aws_lambda_permission.disconnect
  id = "cloud-resume-disconnect/5e74a616-a679-5813-bf5b-cb87e3d8dd2e"
}

import {
  to = aws_lambda_permission.visit
  id = "cloud-resume-visitor/3456a43a-1a29-50ba-a8b3-d80667194c98"
}

import {
  to = aws_lambda_permission.get_count
  id = "cloud-resume-visitor/2a775fbb-f273-5ad8-b8e6-654f75b5ce04"
}

import {
  to = aws_lambda_permission.default
  id = "cloud-resume-visitor/afdb47f4-942f-54e7-a400-ec9c9bb6c354"
}
# Website bucket
import {
  to = aws_s3_bucket.website
  id = "arman-cloud-resume-prod"
}

# Public access block
import {
  to = aws_s3_bucket_public_access_block.website
  id = "arman-cloud-resume-prod"
}

# Ownership controls
import {
  to = aws_s3_bucket_ownership_controls.website
  id = "arman-cloud-resume-prod"
}

# Bucket versioning
import {
  to = aws_s3_bucket_versioning.website
  id = "arman-cloud-resume-prod"
}

# Bucket encryption
import {
  to = aws_s3_bucket_server_side_encryption_configuration.website
  id = "arman-cloud-resume-prod"
}
# CloudFront Origin Access Control
import {
  to = aws_cloudfront_origin_access_control.website
  id = "E3D6GF3AQDO9OZ"
}

# CloudFront distribution
import {
  to = aws_cloudfront_distribution.website
  id = "E2SEWS51WXHKL"
}

# S3 bucket policy
import {
  to = aws_s3_bucket_policy.website
  id = "arman-cloud-resume-prod"
}

import {
  to = aws_cloudwatch_log_group.visitor
  id = "/aws/lambda/cloud-resume-visitor"
}

import {
  to = aws_cloudwatch_log_group.connect
  id = "/aws/lambda/cloud-resume-connect"
}

import {
  to = aws_cloudwatch_log_group.disconnect
  id = "/aws/lambda/cloud-resume-disconnect"
}

import {
  to = aws_cloudwatch_log_group.broadcast
  id = "/aws/lambda/cloud-resume-broadcast"
}

import {
  to = aws_sns_topic.alerts
  id = "arn:aws:sns:us-west-2:637088271125:cloud-resume-alerts"
}

# API Gateway alarms

import {
  to = aws_cloudwatch_metric_alarm.api_execution_errors
  id = "cloud-resume-api-execution-errors"
}

import {
  to = aws_cloudwatch_metric_alarm.api_integration_errors
  id = "cloud-resume-api-integration-errors"
}

# Lambda alarms

import {
  to = aws_cloudwatch_metric_alarm.broadcast_errors
  id = "cloud-resume-broadcast-errors"
}

import {
  to = aws_cloudwatch_metric_alarm.connect_errors
  id = "cloud-resume-connect-errors"
}

import {
  to = aws_cloudwatch_metric_alarm.disconnect_errors
  id = "cloud-resume-disconnect-errors"
}

import {
  to = aws_cloudwatch_metric_alarm.visitor_errors
  id = "cloud-resume-visitor-errors"
}

# DynamoDB alarms

import {
  to = aws_cloudwatch_metric_alarm.connections_read_throttles
  id = "cloud-resume-connections-read-throttles"
}

import {
  to = aws_cloudwatch_metric_alarm.connections_write_throttles
  id = "cloud-resume-connections-write-throttles"
}

import {
  to = aws_cloudwatch_metric_alarm.visitors_read_throttles
  id = "cloud-resume-visitors-read-throttles"
}

import {
  to = aws_cloudwatch_metric_alarm.visitors_write_throttles
  id = "cloud-resume-visitors-write-throttles"
}

# AWS Budget
import {
  to = aws_budgets_budget.cloud_resume
  id = "637088271125:cloud-resume-monthly-budget"
}

import {
  to = aws_route53_zone.website
  id = "Z073887211OC8F5XZVCJZ"
}