module "core" {
  source       = "../../modules/core"
  project_name = var.project_name
}

module "compute" {
  source       = "../../modules/compute"
  project_name = var.project_name
}
