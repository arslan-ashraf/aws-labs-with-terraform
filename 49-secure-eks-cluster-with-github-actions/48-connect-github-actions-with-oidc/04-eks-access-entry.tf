# aws_eks_access_entry links an IAM principal (user or role through 
# principal_arn) to a specific EKS cluster (through cluster_name) 
# so it can authenticate to and use kubernetes APIs
resource "aws_eks_access_entry" "github_actions_eks_access" {
  cluster_name  = local.eks_cluster_name
  principal_arn = aws_iam_role.github_actions_role.arn
  type          = "STANDARD"
}


# aws_eks_access_policy_association attaches an aws managed k8s 
# permissions policy to an existing aws_eks_access_entry, defining what  
# that IAM user or role is actually allowed to do inside the cluster
# aws_eks_access_entry handles authentication (who can enter the cluster)
# aws_eks_access_policy_association handles authorization (what they can do)
resource "aws_eks_access_policy_association" "github_actions_eks_permissions" {
  cluster_name  = local.eks_cluster_name
  principal_arn = aws_iam_role.github_actions_role.arn

  # aws managed k8s permission policy, it authorizes k8s operations
  # however, its permissions are quite broad
  policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSEditPolicy"

  # permissions scope, cluster-wide or namespace-wide
  # namespace must exist
  access_scope {
    type = "namespace"

    namespaces = [
      "default",
      # "production"
    ]
  }

  depends_on = [
    aws_eks_access_entry.github_actions_eks_access
  ]
}