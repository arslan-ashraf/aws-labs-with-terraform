This is the first lab that uses `terraform.tfvars` file.  This is the file that provides dynamic varibles injected at run time unless defaults are provided in the `variable` blocks.  

While `terraform.tfvars` is the default file, custom files can also be passed, for example for different environments such as `development.tfvars` or `production.tfvars`.

But these custom names require Terrafom cli command overrides and there is an order of precedence that Terraform applies.

Variable Precedence Order (from highest to lowest priority):

1. CLI -var and -var-file flags processed in the exact order they appear on the command line, so:
	- -var-file="prod.tfvars" -var="instance_type=t3.large" ensures instance_type overrides whatever is inside prod.tfvars
	- -var-file="base.tfvars" -var-file="override.tfvars" allows override.tfvars to overwrite shared keys from base.tfvars.

2. Any *.auto.tfvars or *.auto.tfvars.json files (processed in lexical/alphabetical order)

3. terraform.tfvars.json file (if present)

4. terraform.tfvars file (if present)

5. Environment variables (TF_VAR_<name>)

6. Default value provided in `varialbe` block