
# DynamoDB page-view counter

resource "aws_dynamodb_table" "visitors" {
  name         = "cloud-resume-visitors"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"
  table_class  = "STANDARD"

  attribute {
    name = "id"
    type = "S"
  }

  stream_enabled   = true
  stream_view_type = "NEW_IMAGE"

  point_in_time_recovery {
    enabled = false
  }

  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Project     = "cloud-resume-challenge"
    Environment = "prod"
    ManagedBy   = "manual"
  }
}


# DynamoDB WebSocket connection tracking

resource "aws_dynamodb_table" "connections" {
  name         = "cloud-resume-connections"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "connectionId"
  table_class  = "STANDARD"

  attribute {
    name = "connectionId"
    type = "S"
  }

  stream_enabled   = true
  stream_view_type = "NEW_AND_OLD_IMAGES"

  ttl {
    attribute_name = "expiresAt"
    enabled        = true
  }

  point_in_time_recovery {
    enabled = false
  }

  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Project     = "cloud-resume-challenge"
    Environment = "prod"
    ManagedBy   = "terraform"
  }
}
