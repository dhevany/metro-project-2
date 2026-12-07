# dynamo-api

Serverless CRUD API: API Gateway (HTTP API) + Lambda (Python 3.12) + DynamoDB, deployed with Terraform.

## Deploy
    terraform init
    terraform plan
    terraform apply

## Test
    API=$(terraform output -raw api_url)
    curl -X POST "${API}items" -H "Content-Type: application/json" -d '{"name":"Laptop","price":1200}'
    curl "${API}items"

## Clean up
    terraform destroy
