resource "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"

  client_id_list = [
    "sts.amazonaws.com"
  ]

  tags = {
    Environment = "prod"
    ManagedBy   = "Terraform"
    Project     = "cloud-resume-challenge"
  }
}
# GitHub Actions deployment role
resource "aws_iam_role" "github_deployment" {
  name                 = "cloud-resume-github-deployment-role"
  description          = "Allows GitHub Actions to assume a deployment role on AWS."
  max_session_duration = 3600

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Federated = aws_iam_openid_connect_provider.github.arn
        }

        Action = "sts:AssumeRoleWithWebIdentity"

        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
            "token.actions.githubusercontent.com:sub" = "repo:ArmanSahota@109508805/cloud-resume-challenge@1497277742:ref:refs/heads/main"
          }
        }
      }
    ]
  })

  tags = {
    Environment = "prod"
    ManagedBy   = "Terraform"
    Project     = "cloud-resume-challenge"
  }
}
# GitHub Actions deployment permissions
resource "aws_iam_policy" "github_deployment" {
  name        = "cloud-resume-github-deployment-policy"
  path        = "/"
  description = "Allows GitHub Actions to deploy frontend and backend application code."

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "ListWebsiteBucket"
        Effect = "Allow"

        Action = [
          "s3:ListBucket",
          "s3:GetBucketLocation"
        ]

        Resource = aws_s3_bucket.website.arn
      },
      {
        Sid    = "UploadWebsiteFiles"
        Effect = "Allow"

        Action = [
          "s3:PutObject"
        ]

        Resource = "${aws_s3_bucket.website.arn}/*"
      },
      {
        Sid    = "DeployLambdaCode"
        Effect = "Allow"

        Action = [
          "lambda:UpdateFunctionCode",
          "lambda:GetFunctionConfiguration"
        ]

        Resource = [
          aws_lambda_function.connect.arn,
          aws_lambda_function.disconnect.arn,
          aws_lambda_function.visitor.arn,
          aws_lambda_function.broadcast.arn
        ]
      },
      {
        Sid    = "InvalidateCloudFrontCache"
        Effect = "Allow"

        Action = [
          "cloudfront:CreateInvalidation",
          "cloudfront:GetInvalidation"
        ]

        Resource = aws_cloudfront_distribution.website.arn
      }
    ]
  })

  tags = {
    Environment = "prod"
    ManagedBy   = "Terraform"
    Project     = "cloud-resume-challenge"
  }
}
# Attach deployment permissions to the GitHub IAM role
resource "aws_iam_role_policy_attachment" "github_deployment" {
  role       = aws_iam_role.github_deployment.name
  policy_arn = aws_iam_policy.github_deployment.arn
}