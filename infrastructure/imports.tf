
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