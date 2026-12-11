terraform {
  backend "s3" {
    bucket         = "online-boutique-tfstate-302913438297-us-east-1"
    key            = "prod/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "online-boutique-tfstate-lock"
    encrypt        = true
  }
}
