# Mocked provider only. Never contacts AWS or creates billable infrastructure.
mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = {
      names = ["ap-southeast-1a", "ap-southeast-1b"]
    }
  }
  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
    }
  }
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::123456789012:role/mock-lab"
    }
  }
  mock_resource "aws_ecr_repository" {
    defaults = {
      arn            = "arn:aws:ecr:ap-southeast-1:123456789012:repository/mock-lab/api"
      repository_url = "123456789012.dkr.ecr.ap-southeast-1.amazonaws.com/mock-lab/api"
    }
  }
  mock_resource "aws_eks_cluster" {
    defaults = {
      arn = "arn:aws:eks:ap-southeast-1:123456789012:cluster/mock-lab"
    }
  }
}

variables {
  region             = "ap-southeast-1"
  name               = "portfolio-mock"
  kubernetes_version = "1.34"
  api_cidrs          = ["203.0.113.10/32"]
}

run "mocked_baseline" {
  command = apply

  assert {
    condition     = length(aws_subnet.private) == 2 && length(aws_subnet.public) == 2
    error_message = "Expected public/private subnets in two zones."
  }
  assert {
    condition     = aws_eks_cluster.lab.vpc_config[0].endpoint_private_access && aws_eks_cluster.lab.vpc_config[0].endpoint_public_access
    error_message = "Expected private API access plus restricted public access."
  }
  assert {
    condition     = contains(aws_eks_cluster.lab.vpc_config[0].public_access_cidrs, "203.0.113.10/32") && !contains(aws_eks_cluster.lab.vpc_config[0].public_access_cidrs, "0.0.0.0/0")
    error_message = "EKS API access must not be open to the internet."
  }
  assert {
    condition     = aws_eks_node_group.lab.scaling_config[0].min_size == 2
    error_message = "Expected a minimum of two managed workers."
  }
  assert {
    condition     = aws_ecr_repository.app.image_tag_mutability == "IMMUTABLE" && aws_ecr_repository.app.image_scanning_configuration[0].scan_on_push
    error_message = "Expected immutable ECR tags and scan-on-push."
  }
  assert {
    condition     = length(aws_instance.ansible) == 0 && length(aws_iam_role.github) == 0
    error_message = "Optional VM and GitHub IAM role should not be created by default."
  }
}

run "reject_open_api" {
  command = plan
  variables {
    api_cidrs = ["0.0.0.0/0"]
  }
  expect_failures = [var.api_cidrs]
}
