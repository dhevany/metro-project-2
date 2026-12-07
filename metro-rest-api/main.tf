terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
  }
}

variable "aws_region" {
  type = string
}

variable "dynamodb_lambda_name" {
  type    = string
  default = "ProcessDynamoDB"
}

variable "app2_bucket_name" {
  type = string
}

variable "s3_lambda_role_name" {
  type = string
}

variable "glue_lambda_role_name" {
  type = string
}

variable "glue_job_name" {
  type = string
}

provider "aws" {
  region = var.aws_region
}

data "aws_lambda_function" "dynamodb" {
  function_name = var.dynamodb_lambda_name
}

data "aws_iam_role" "s3" {
  name = var.s3_lambda_role_name
}

data "aws_iam_role" "glue" {
  name = var.glue_lambda_role_name
}

locals {
  functions = {
    s3 = {
      name        = "ProcessS3Object"
      role_arn    = data.aws_iam_role.s3.arn
      environment = { BUCKET_NAME = var.app2_bucket_name }
    }
    glue = {
      name        = "ProcessGlueJob"
      role_arn    = data.aws_iam_role.glue.arn
      environment = { GLUE_JOB_NAME = var.glue_job_name }
    }
  }
}

data "archive_file" "function" {
  for_each = local.functions

  type        = "zip"
  source_file = "${path.module}/lambda/${each.key}.py"
  output_path = "${path.module}/${each.key}-package.zip"
}

resource "aws_lambda_function" "app" {
  for_each = local.functions

  function_name    = each.value.name
  role             = each.value.role_arn
  runtime          = "python3.12"
  handler          = "${each.key}.lambda_handler"
  filename         = data.archive_file.function[each.key].output_path
  source_code_hash = data.archive_file.function[each.key].output_base64sha256
  timeout          = 15

  environment {
    variables = each.value.environment
  }
}
