
provider "aws" {
  region = "us-west-2"

  allowed_account_ids = [
    "637088271125"
  ]
}

provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"

  allowed_account_ids = [
    "637088271125"
  ]
}
