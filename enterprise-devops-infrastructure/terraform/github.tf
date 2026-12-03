# Optional GitHub Actions deployment identity. The OIDC provider must already exist.
resource "aws_iam_role" "github" {
  count = var.github_repository == "" ? 0 : 1
  name  = "${var.name}-github-deploy"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = "sts:AssumeRoleWithWebIdentity"
      Principal = { Federated = var.github_oidc_provider_arn }
      Condition = { StringEquals = {
        "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
        "token.actions.githubusercontent.com:sub" = "repo:${var.github_repository}:environment:portfolio-aws"
      } }
    }]
  })
  lifecycle {
    precondition {
      condition     = can(regex("^arn:[^:]+:iam::[0-9]{12}:oidc-provider/token.actions.githubusercontent.com$", var.github_oidc_provider_arn))
      error_message = "Configure an existing GitHub OIDC provider ARN first."
    }
  }
}
resource "aws_iam_role_policy" "github" {
  count = length(aws_iam_role.github)
  name  = "deploy-portfolio-api"
  role  = aws_iam_role.github[0].id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Effect = "Allow", Action = ["ecr:GetAuthorizationToken"], Resource = "*" },
      { Effect = "Allow", Action = ["ecr:BatchCheckLayerAvailability", "ecr:InitiateLayerUpload", "ecr:UploadLayerPart", "ecr:CompleteLayerUpload", "ecr:PutImage", "ecr:BatchGetImage", "ecr:GetDownloadUrlForLayer"], Resource = aws_ecr_repository.app.arn },
      { Effect = "Allow", Action = ["eks:DescribeCluster"], Resource = aws_eks_cluster.lab.arn }
    ]
  })
}
resource "aws_eks_access_entry" "github" {
  count         = length(aws_iam_role.github)
  cluster_name  = aws_eks_cluster.lab.name
  principal_arn = aws_iam_role.github[0].arn
  type          = "STANDARD"
}
resource "aws_eks_access_policy_association" "github" {
  count         = length(aws_iam_role.github)
  cluster_name  = aws_eks_cluster.lab.name
  principal_arn = aws_eks_access_entry.github[0].principal_arn
  policy_arn    = "arn:${data.aws_partition.current.partition}:eks::aws:cluster-access-policy/AmazonEKSEditPolicy"
  access_scope {
    type       = "namespace"
    namespaces = ["portfolio"]
  }
}
