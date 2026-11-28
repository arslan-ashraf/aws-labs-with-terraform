This lab combines labs 40 and 48 (with modifications to both labs) and we deploy to it securely with an automated CI pipeline with Github Actions.  We have a tightened EKS cluster (lab 40) and we setup Github OIDC (lab 48) to connect to AWS securely with a secretless method using short lived credentials through AWS IAM.

We test this lab as follows:

1. Run Terraform.

2. Connect local kubectl to the EKS cluster using the using the `aws eks update-cubeconfig ...` command found easily in Terraforms output.  It should be:
```
aws eks update-kubeconfig --region us-east-1 --name example_eks_cluster
```

3. Run the Docker script to create the Docker image and push it to ECR:

```
./run-docker.sh
```

4. Update `eks-test.yaml` file with the name of the Docker image uploaded to ECR.  It should be like this:
```
<aws_account_id>.dkr.ecr.us-east-1.amazonaws.com/example_repo:latest
```

5. Create the Kubernetes resources:

```
kubectl apply -f eks-test.yaml
```

4. Now, exec into the Nginx pod:

```
kubectl exec -i deployment/eks-test -- //bin/sh
```

and print the `index.html` file:
```
cat /usr/share/nginx/html/index.html
```

This should print all of the contents of `index.html` file if everything is working correctly.