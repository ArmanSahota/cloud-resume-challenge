# Visitor DynamoDB Stream Event Source Mapping
resource "aws_lambda_event_source_mapping" "visitors" {
  event_source_arn = aws_dynamodb_table.visitors.stream_arn
  function_name    = aws_lambda_function.broadcast.arn

  starting_position                  = "LATEST"
  batch_size                         = 10
  maximum_batching_window_in_seconds = 0
  parallelization_factor             = 1
  maximum_record_age_in_seconds      = 300
  bisect_batch_on_function_error     = false
  maximum_retry_attempts             = 3
  tumbling_window_in_seconds         = 0
  enabled                            = true
}

# Connections DynamoDB Stream Event Source Mapping
resource "aws_lambda_event_source_mapping" "connections" {
  event_source_arn = aws_dynamodb_table.connections.stream_arn
  function_name    = aws_lambda_function.broadcast.arn

  starting_position                  = "LATEST"
  batch_size                         = 10
  maximum_batching_window_in_seconds = 0
  parallelization_factor             = 1
  maximum_record_age_in_seconds      = 300
  bisect_batch_on_function_error     = false
  maximum_retry_attempts             = 3
  tumbling_window_in_seconds         = 0
  enabled                            = true
}