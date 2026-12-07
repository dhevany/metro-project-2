# Metro REST API

Use this standalone Terraform configuration when creating the shared Regional REST API. If the existing DynamoDB project already manages the API you want to share, add the S3 and Glue routes to that project's API and deployment instead of applying this as a second API.

| Route | Method | Function |
|---|---|---|
| /records | GET, POST | Existing ProcessDynamoDB |
| /processobject | GET, POST | New ProcessS3Object |
| /processglue | POST | New ProcessGlueJob |

The API Gateway resources use ANY and require IAM-signed requests. The Lambda handlers decide which methods to process.

## Configure and deploy

Install Terraform 1.5+ and configure AWS CLI credentials for the Metro AWS account. Extract the ZIP, open the project folder, and run these commands in PowerShell.

```powershell
Copy-Item terraform.tfvars.example terraform.tfvars
aws sts get-caller-identity
```

Edit terraform.tfvars with the existing AWS resource names. The DynamoDB Lambda, App2 bucket and Glue job must already be available. The S3 Lambda execution role must allow s3:PutObject and s3:GetObject on the App2 bucket's objects/* prefix. The Glue Lambda execution role must allow glue:StartJobRun on the existing job. Both roles must trust Lambda and should have CloudWatch Logs permissions. The Glue job itself uses its own execution role.

```powershell
terraform init
terraform fmt
terraform validate
terraform plan -out=metro.tfplan
terraform apply metro.tfplan
terraform output api_urls
```

## Test in Postman

Use AWS Signature authorization with service execute-api and the region from terraform.tfvars. Supply a session token when using temporary credentials. The signing identity needs execute-api:Invoke for the desired route and method.

- Use GET on the records URL with ?id=1001 to retrieve an existing DynamoDB record.
- Use POST on the processobject URL with a JSON body of {"name":"hello.txt","content":"Hello from Metro"}. It should return 200. Posting the same name replaces the content.
- Use GET on the processobject URL with ?name=hello.txt. It should return 200 and the saved text.
- Use POST on the processglue URL with an empty body. It should return 202 and the Glue job run ID. Confirm the job status in the Glue console.
