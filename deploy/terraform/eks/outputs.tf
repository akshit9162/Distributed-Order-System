output "cluster_name" {
  value = module.eks.cluster_name
}

output "kubeconfig_command" {
  value = "aws eks update-kubeconfig --region ${var.region} --name ${module.eks.cluster_name}"
}

# Pass as image.registry in values-eks.yaml (keep the trailing slash).
output "ecr_registry" {
  value = "${split("/", aws_ecr_repository.service["order-service"].repository_url)[0]}/"
}
