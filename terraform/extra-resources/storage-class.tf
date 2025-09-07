# GP3 StorageClass - Apply this after EKS cluster is created
resource "kubernetes_manifest" "gp3_storage_class" {
  manifest = {
    apiVersion = "storage.k8s.io/v1"
    kind       = "StorageClass"
    metadata = {
      name = "gp3"
      annotations = {
        "storageclass.kubernetes.io/is-default-class" = "true"
      }
    }
    provisioner          = "kubernetes.io/aws-ebs"
    volumeBindingMode    = "WaitForFirstConsumer"
    parameters = {
      type      = "gp3"
      encrypted = "true"
    }
  }

  depends_on = [module.eks]
}