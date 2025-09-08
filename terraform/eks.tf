# Local variables for EKS cluster
locals {
  name = "k8s"
  tags = {
    Environment = var.env
    Creator     = var.creator
  }
}


# IAM role for EBS CSI driver
resource "aws_iam_role" "ebs_csi_driver_role" {
  name = "AmazonEKS_EBS_CSI_Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "pods.eks.amazonaws.com"
        }
        Action = [
          "sts:AssumeRole",
          "sts:TagSession"
        ]
      }
    ]
  })
  tags = local.tags
}

# Attach policy to EBS CSI driver role
resource "aws_iam_role_policy_attachment" "ebs_csi_driver_policy" {
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
  role       = aws_iam_role.ebs_csi_driver_role.name
}

# IAM role for VPC CNI
resource "aws_iam_role" "vpc_cni_role" {
  name = "AmazonEKS_CNI_Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "pods.eks.amazonaws.com"
        }
        Action = [
          "sts:AssumeRole",
          "sts:TagSession"
        ]
      }
    ]
  })
  tags = local.tags
}

# Attach policy to VPC CNI role
resource "aws_iam_role_policy_attachment" "vpc_cni_policy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
  role       = aws_iam_role.vpc_cni_role.name
}

# SSM policy to the node group role
resource "aws_iam_role_policy_attachment" "ssm_managed_instance" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  role       = module.eks.eks_managed_node_groups["default"].iam_role_name
}

# EKS Cluster
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "21.1.5"

  name    = var.cluster_name
  kubernetes_version = var.cluster_version

  endpoint_public_access  = true
  endpoint_private_access = true

  # Optional: Adds the current caller identity as an administrator via cluster access entry
  enable_cluster_creator_admin_permissions = true

  # Disable KMS encryption
  create_kms_key = false
  encryption_config = null

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.public_subnets

  addons = {

    vpc-cni = {
      before_compute = true
      most_recent = true
      configuration_values = jsonencode({
        env = {
          ENABLE_PREFIX_DELEGATION          = "true"
          ENABLE_POD_ENI                    = "true"
          POD_SECURITY_GROUP_ENFORCING_MODE = "standard"
          WARM_PREFIX_TARGET                = "1"
          MINIMUM_IP_TARGET                 = "10"
          WARM_IP_TARGET                    = "5"
          WARM_ENI_TARGET                   = "1"
        }
        nodeAgent = {
          enablePolicyEventLogs = "true"
        }
        enableNetworkPolicy = "true"
      })
      resolve_conflicts = "OVERWRITE"
      pod_identity_association = [{
        service_account = "aws-node"
        role_arn        = aws_iam_role.vpc_cni_role.arn
      }]
    }

    coredns = {
      most_recent       = true
      resolve_conflicts = "OVERWRITE"
    }

    kube-proxy = {
      most_recent       = true
      resolve_conflicts = "OVERWRITE"
    }

    eks-pod-identity-agent = {
      before_compute = true
      most_recent       = true
      resolve_conflicts = "OVERWRITE"
    }

    aws-ebs-csi-driver = {
      most_recent       = true
      resolve_conflicts = "OVERWRITE"
      pod_identity_association = [{
        service_account = "ebs-csi-controller-sa"
        role_arn        = aws_iam_role.ebs_csi_driver_role.arn
      }]
    }
  }


  eks_managed_node_groups = {
    default = {

      capacity_type = "SPOT"

      #instance_types = ["m7a.medium", "m7i-flex.large", "m6i.large", "m6a.large", "m5.large", "m5a.large"]
      instance_types = ["m7a.large"]
      key_name       = aws_key_pair.ics.key_name

      ami_type = "AL2023_x86_64_STANDARD"

      min_size     = 1
      max_size     = 6
      desired_size = 2

      # Enable node auto-repair
      node_repair_config = {
        enabled = true
      }

      update_config = {
        max_unavailable_percentage = 50
      }

      labels = {
        workshop-default = "yes"
      }
    }
  }

  tags = local.tags
}

# Security group rule to allow all traffic between EKS managed nodes
resource "aws_security_group_rule" "node_to_node_all_traffic" {
  type                     = "ingress"
  from_port                = 0
  to_port                  = 65535
  protocol                 = "-1"
  source_security_group_id = module.eks.node_security_group_id
  security_group_id        = module.eks.node_security_group_id
  description              = "Allow all traffic between EKS managed nodes"
}

