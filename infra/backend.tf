terraform {
  backend "s3" {
    bucket       = "glance-ecs-tfstate-770457183991"
    key          = "glance/terraform.tfstate"
    region       = "eu-north-1"
    encrypt      = true
    use_lockfile = true
  }
}
