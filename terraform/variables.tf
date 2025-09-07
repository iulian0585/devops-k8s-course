variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
  default     = "eks-workshop"
}

variable "cluster_version" {
  description = "EKS cluster version."
  type        = string
  default     = "1.33"
}

variable "vpc_cidr" {
  description = "Defines the CIDR block used on Amazon VPC created for Amazon EKS."
  type        = string
  default     = "10.42.0.0/16"
}

variable "aws_region" {
  description = "AWS region to deploy the EKS cluster"
  type        = string
  default     = "eu-west-1"
}

variable "env" {
  description = "The environment name (e.g., dev, prod)"
  type        = string
  default     = "dev"
}

variable "creator" {
  type        = string
  default     = "Managed by Terraform"
  description = "The creator of the resources"
}