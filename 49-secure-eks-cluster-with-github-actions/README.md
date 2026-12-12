This lab combines labs 40 and 48 (with modifications to both labs) and we deploy to it securely with an automated CI pipeline with Github Actions.  We have a tightened EKS cluster (lab 40) and we setup Github OIDC (lab 48) to connect to AWS securely with a secretless method using short lived credentials through AWS IAM.

We test this lab as follows:

1. Run Terraform.

2. In Github repo settings, add secret with key `AWS_GITHUB_ACTIONS_ROLE_ARN` and value as the actual IAM role arn in the AWS console which is also printed in the Terraform outputs `github_actions_role_arn`.

3. Run the Github Actions pipeline which can be triggered manually in the Github console.