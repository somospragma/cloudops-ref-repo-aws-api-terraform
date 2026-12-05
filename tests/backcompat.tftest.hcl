# Retrocompatibilidad: configuracion que NO usa los campos nuevos.
# Las aserciones solo usan valores que ya produce la v1.1.0 (nombres fisicos, claves de
# for_each y atributos), por lo que este archivo pasa igual contra upstream/main.
# Sin credenciales ni acceso a AWS: terraform init -backend=false && terraform test

mock_provider "aws" {
  alias = "project"

  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
    }
  }

  # disable_execute_api_endpoint es Optional+Computed en el provider: con el atributo sin
  # definir, el valor lo decide el provider (aqui el mock, con un valor distinguible).
  mock_resource "aws_api_gateway_rest_api" {
    defaults = {
      disable_execute_api_endpoint = true
    }
  }
}

variables {
  common_tags       = { Environment = "dev" }
  aws_region        = "us-east-1"
  environment       = "dev"
  client            = "acme"
  project           = "demo"
  application       = "orders"
  functionality     = "v1"
  lambda_name       = "lambda-orders"
  stage_name        = "dev"
  api_template      = "data:application/json;base64,${base64encode(file("./tests/fixtures/api_template.json"))}"
  api_template_vars = {}
  private_api_vpce  = null
}

run "a_api_regional_sin_campos_nuevos" {
  providers = { aws.project = aws.project }

  assert {
    condition     = aws_api_gateway_rest_api.this.name == "demo-acme-dev-api-orders-v1"
    error_message = "Nombre fisico del API distinto al de v1.1.0"
  }
  assert {
    condition     = aws_api_gateway_stage.stage.stage_name == "dev"
    error_message = "stage_name distinto al de v1.1.0"
  }
  assert {
    condition     = aws_api_gateway_rest_api.this.endpoint_configuration[0].types == tolist(["REGIONAL"])
    error_message = "El tipo de endpoint por defecto debe seguir siendo REGIONAL"
  }
  assert {
    condition     = length(aws_api_gateway_domain_name.this) == 0 && length(aws_api_gateway_base_path_mapping.this) == 0
    error_message = "Sin custom_domain_name no debe haber dominio ni mapping"
  }
  assert {
    condition     = length(aws_api_gateway_stage.stage.access_log_settings) == 0
    error_message = "Sin access_log no debe haber access_log_settings"
  }
  assert {
    condition     = jsondecode(aws_api_gateway_rest_api.this.body).info.title == "demo-acme-dev-api-orders-v1"
    error_message = "El render del template (api_name) debe ser el de v1.1.0"
  }
  assert {
    condition     = jsondecode(aws_api_gateway_rest_api.this.body).paths["/hello"].get["x-amazon-apigateway-integration"].uri == "arn:aws:apigateway:us-east-1:lambda:path/2015-03-31/functions/arn:aws:lambda:us-east-1:123456789012:function:acme-demo-dev-lambda-orders/invocations"
    error_message = "El render del template (aws_region, account_id, lambda_function_name) debe ser el de v1.1.0"
  }

  # Sin disable_execute_api_endpoint el modulo NO envia el atributo (no fuerza false): con el
  # mock, el valor que se ve es el del provider. Si el modulo enviara false, esto fallaria.
  assert {
    condition     = aws_api_gateway_rest_api.this.disable_execute_api_endpoint == true
    error_message = "El modulo no debe definir disable_execute_api_endpoint cuando la variable es null"
  }

  # El disparador del deployment es el de v1.1.0: solo el hash del body (sin clave nueva).
  assert {
    condition     = toset(keys(aws_api_gateway_deployment.this.triggers)) == toset(["redeployment"])
    error_message = "Sin disable_execute_api_endpoint, triggers debe tener solo la clave redeployment"
  }
}
