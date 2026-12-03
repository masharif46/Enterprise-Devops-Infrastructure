output "region" {
  value = var.region
}
output "cluster_name" {
  value = aws_eks_cluster.lab.name
}
output "ecr_repository_url" {
  value = aws_ecr_repository.app.repository_url
}
output "github_role_arn" {
  value = try(aws_iam_role.github[0].arn, null)
}
output "ansible_public_ip" {
  value = try(aws_instance.ansible[0].public_ip, null)
}
