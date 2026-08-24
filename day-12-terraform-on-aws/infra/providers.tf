provider "aws" {
  region = var.region

  # Every resource gets these tags, so cost reports and cleanup can find them.
  default_tags {
    tags = {
      project     = "aws-30-days"
      environment = var.environment
      managed_by  = "terraform"
    }
  }
}
