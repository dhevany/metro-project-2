locals {
  routes = {
    records = {
      name = data.aws_lambda_function.dynamodb.function_name
      uri  = data.aws_lambda_function.dynamodb.invoke_arn
    }
    processobject = {
      name = aws_lambda_function.app["s3"].function_name
      uri  = aws_lambda_function.app["s3"].invoke_arn
    }
    processglue = {
      name = aws_lambda_function.app["glue"].function_name
      uri  = aws_lambda_function.app["glue"].invoke_arn
    }
  }
}

resource "aws_api_gateway_rest_api" "metro" {
  name = "MetroRestAPI"

  endpoint_configuration {
    types = ["REGIONAL"]
  }
}

resource "aws_api_gateway_resource" "route" {
  for_each = local.routes

  rest_api_id = aws_api_gateway_rest_api.metro.id
  parent_id   = aws_api_gateway_rest_api.metro.root_resource_id
  path_part   = each.key
}

resource "aws_api_gateway_method" "route" {
  for_each = local.routes

  rest_api_id   = aws_api_gateway_rest_api.metro.id
  resource_id   = aws_api_gateway_resource.route[each.key].id
  http_method   = "ANY"
  authorization = "AWS_IAM"
}

resource "aws_api_gateway_integration" "route" {
  for_each = local.routes

  rest_api_id             = aws_api_gateway_rest_api.metro.id
  resource_id             = aws_api_gateway_resource.route[each.key].id
  http_method             = aws_api_gateway_method.route[each.key].http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = each.value.uri
}

resource "aws_api_gateway_deployment" "metro" {
  rest_api_id = aws_api_gateway_rest_api.metro.id

  triggers = {
    redeployment = sha1(jsonencode([
      for path in keys(local.routes) : {
        path          = aws_api_gateway_resource.route[path].path
        method        = aws_api_gateway_method.route[path].http_method
        authorization = aws_api_gateway_method.route[path].authorization
        backend       = aws_api_gateway_integration.route[path].uri
        backend_type  = aws_api_gateway_integration.route[path].type
        backend_method = aws_api_gateway_integration.route[path].integration_http_method
      }
    ]))
  }

  depends_on = [aws_api_gateway_integration.route]

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_api_gateway_stage" "lab" {
  rest_api_id   = aws_api_gateway_rest_api.metro.id
  deployment_id = aws_api_gateway_deployment.metro.id
  stage_name    = "lab"
}

resource "aws_lambda_permission" "api_gateway" {
  for_each = local.routes

  statement_id  = "AllowMetroApi-${aws_api_gateway_rest_api.metro.id}-${each.key}"
  action        = "lambda:InvokeFunction"
  function_name = each.value.name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.metro.execution_arn}/${aws_api_gateway_stage.lab.stage_name}/*/${each.key}"
}

output "api_urls" {
  value = {
    for path in keys(local.routes) :
    path => "${aws_api_gateway_stage.lab.invoke_url}/${path}"
  }
}
