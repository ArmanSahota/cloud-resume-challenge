
terraform {
  backend "s3" {
    bucket       = "arman-cloud-resume-tfstate-637088271125"
    key          = "prod/terraform.tfstate"
    region       = "us-west-2"
    encrypt      = true
    use_lockfile = true
  }
}
