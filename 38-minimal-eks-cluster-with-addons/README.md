We build on lab 37 by keeping everything the same but adding various AWS EKS Addons such as Pod Identity Agent (PIAgent) and various others.  Additionally, we also configure Pod Identity Associations (PIAssoc) for pods in the EKS cluster.

The purpose of EKS Addons is that they let Kubernetes applications use AWS resources as if they were native Kubernetes resources. 

The PIAgent is the node-level daemon that fetches credentials, while a PIAssoc is the AWS configuration rule that maps a K8s Service Account to an IAM Role.

The PIAssoc is an AWS API configuration mapping stored in the EKS control plane that defines who is allowed to get what permissions, and the PIAgent actually delivers those credentials to the running pods.

PIAgent intercepts credential requests from Pods and exchanges tokens with AWS.  The PIAgent is created once per cluster and the PIAssoc has to be created one per K8s Service Account for every app/role pair you want to connect.

![Alt Text](aws-eks-driver-addons.png)

The purpose of PIAssoc is to allow pods in the cluster to gain access to AWS services such as S3, EBS volumes, SQS, SecretsManager and more without storing any AWS secret access keys.  

PIAssoc is an AWS-managed mechanism that links a Kubernetes service account with an IAM role. The EKS Pod Identity Agent (PIAgent) is a daemon running inside every worker node in the EKS cluster that other pods access through the service account.  The PIAgent then reaches out to AWS services and its the PIAssoc that determines whether permission is allowed or not.

![Alt Text](aws-eks-pod-identity-association.png)

The drivers provide functionality, while PIAssoc provides AWS credentials and permissions, and the PIAgent makes AWS API calls.

**EBS CSI Driver** - Connects Kubernetes persistent storage to Amazon EBS volumes. It can provision, attach, mount, and detach volumes for pods that need persistent disk storage.

Example: a PostgreSQL pod needs a persistent disk that survives pod restarts.

**AWS Secrets Store CSI Driver Provider** - Connects the Kubernetes Secrets Store CSI Driver to AWS SecretsManager and AWS Systems Manager Parameter Store. It lets a pod mount secret values as files, without necessarily storing them in Kubernetes Secret objects.

Example: an application needs a database password stored in AWS Secrets Manager.


We will perform a bunch of tests in the EKS cluster to see if the EKS addons are installed and access to them is working correctly.  We install the following adds:

1. Pod Identity Agent
2. Amazon Secrets and Configuration Provider (ASCP) & Secrets Store CSI Driver
3. EBS CSI Driver

Then we will test each addon by deploying various K8s objects.  Each yaml file is prefixed with the type of test. Apply the yaml files in each directory to start testing.


1. Create a secret in SecretsManager with the name `my-secret` and key with the name `MY_NGINX_PASSWORD` and any arbitrary password value. 

2. Apply the Terraform config.

3. Configure the local machine to connect to the EKS cluster by updating the local kubeconfig using the AWS CLI to point to the new cluster:

```
aws eks update-kubeconfig --region us-east-1 --name example_eks_cluster
```

4. Create the production namespace:

```
kubectl apply -f kubernetes-files/production-namespace.yaml
```

5. Change into the production namespace so all kubectl commands are applied from there:

```
kubectl config set-context --current --namespace=production
```

5. Perform tests layed out above.

## Pod Identity Agent Test 

To test the Pod Identity Agent, we have the file in `read-s3-test`.  Apply the Kubernetes files:

```
kubectl apply -f kubernetes-files/read-s3-test
```

Now run the command to list all S3 buckets:

```
kubectl exec -i aws-cli -- aws s3 ls
```

If this doesn't work, delete the pod and recreate it.


## ASCP & Secrets Store CSI Test

To test ASCP & Secrets Store CSI Driver, apply all the files is in the directory `read-secrets-test`.  To test access to the secrets stored in AWS Secrets Manager, run the following commands to list out the files that contain the secrets and to print out the secrets.  

Apply the Kubernetes files:

```
kubectl apply -f kubernetes-files/read-secrets-test
```

The following is the template for the commands:

```
kubectl exec -i <NGINX_POD_NAME> -n <NAMESPACE> -- ls <MOUNT_PATH>
```

```
kubectl exec -i <NGINX_POD_NAME> -n <NAMESPACE> -- cat <MOUNT_PATH>/<SECRET_NAME>
```

Note: `<MOUNT_PATH>` is the path where the secrets are mounted in the Nginx deployment object with key `mountPath`.


For ours example files, use the commands below.

To list out the files containing secrets (note the two forward slashes //mnt/secrets are used to avoid a Git Bash error, on Unix, only a single forward slash is necessary /mnt/secrets):

```
kubectl exec -i deployment/nginx-secure-deployment -- ls //mnt/secrets
```

To print out the actual secret value:

```
kubectl exec -i deployment/nginx-secure-deployment -- cat //mnt/secrets/MY_NGINX_PASSWORD
```

`MY_NGINX_PASSWORD` is coming from `SecretProviderClass`.


## EBS CSI Driver Test


This test is done with files in `ebs-volumes-test`.  Apply the Kubernetes files:

```
kubectl apply -f kubernetes-files/ebs-volumes-test
```

1. Verify the PVC status (initially, the PVC will be in a Pending state due to `WaitForFirstConsumer`, once the Nginx Pod is scheduled, the status should change to `Bound`):
```
kubectl get pvc ebs-pvc
```

2. Verify the Pod status (it needs to be in the `Running` state):
```
kubectl get pods -l app=nginx
```

3. Test data persistence (create a file inside the mounted EBS directory):
```
kubectl exec -i $(kubectl get pods -l app=nginx -o jsonpath='{.items[0].metadata.name}') -- sh -c "echo 'EBS Working' > /usr/share/nginx/html/index.html"
```

Now, exec into the Nginx pod:
```
kubectl exec -i deployment/nginx-ebs-test -- //bin/sh
```

and print the `index.html` file:
```
cat /usr/share/nginx/html/index.html
```

This should print "EBS Working" if EBS has correctly been provisioned.

4. Test if the data persists even after deleting the pod.  Delete the pod and K8s Deployment will automatically create another one:
```
kubectl delete pod -l app=nginx
```

5.  Once the new pod spins up, test if data has remained persisted:
```
kubectl exec -i $(kubectl get pods -l app=nginx -o jsonpath='{.items[0].metadata.name}') -- cat //usr/share/nginx/html/index.html
```

This should also print "EBS Working".

6. Delete all K8s objects with:
```
kubectl delete -f kubernetes-files/ebs-volumes-test
```

7. Verify that the PersistentVolume and PersistentVolumeClaim are still present:
```
kubectl get pv
kubectl get pvc
```

Also check in the AWS EC2 console under Volumes on the left menu that these EBS volumes are still present.  These may need to be deleted manually but only the PVC needs to be deleted and PV is deleted automatically:
```
kubectl delete pvc <PVC_NAME>
```

8. Force delete the secret in SecretsManager:
```
aws secretsmanager delete-secret \
    --secret-id <secret_name_or_ARN> \
    --force-delete-without-recovery
```