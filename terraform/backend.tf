terraform {
  backend "s3" {
    bucket       = "k8s-workshop-954976320138-terraform-state"
    key          = "terraform.tfstate"
    region       = "eu-west-1"
    use_lockfile = true
  }
}
