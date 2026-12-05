# Funcionalidad nueva: disable_execute_api_endpoint (atributo del API y disparador del redeploy).
# Sin credenciales ni acceso a AWS: terraform init -backend=false && terraform test

mock_provider "aws" {
  alias = "project"

  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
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

run "a_base_sin_la_opcion" {
  providers = { aws.project = aws.project }

  assert {
    condition     = toset(keys(aws_api_gateway_deployment.this.triggers)) == toset(["redeployment"])
    error_message = "Con null no debe agregarse ninguna clave a triggers"
  }
}

# Sobre el estado de la corrida anterior: activar la opcion debe forzar un nuevo deployment
run "b_activar_fuerza_redeploy" {
  providers = { aws.project = aws.project }
  command   = plan

  variables {
    disable_execute_api_endpoint = true
  }

  assert {
    condition     = aws_api_gateway_deployment.this.triggers["disable_execute_api_endpoint"] == "true"
    error_message = "Activar la opcion debe agregar la clave a triggers (AWS solo la aplica tras redesplegar)"
  }
  assert {
    condition     = contains(keys(aws_api_gateway_deployment.this.triggers), "redeployment")
    error_message = "redeployment debe seguir presente"
  }
}

run "a_cerrar_endpoint_execute_api" {
  providers = { aws.project = aws.project }

  variables {
    disable_execute_api_endpoint = true
  }

  assert {
    condition     = aws_api_gateway_rest_api.this.disable_execute_api_endpoint == true
    error_message = "Con true el API debe crearse con el endpoint execute-api deshabilitado"
  }
  assert {
    condition     = aws_api_gateway_rest_api.this.name == "demo-acme-dev-api-orders-v1"
    error_message = "El nombre fisico no debe cambiar al usar la opcion nueva"
  }
  assert {
    condition     = aws_api_gateway_deployment.this.triggers["disable_execute_api_endpoint"] == "true"
    error_message = "triggers debe reflejar true"
  }
}

# Se ejecuta sobre el estado de la corrida anterior: false se envia tal cual (true -> false)
run "b_mantener_endpoint_habilitado" {
  providers = { aws.project = aws.project }

  variables {
    disable_execute_api_endpoint = false
  }

  assert {
    condition     = aws_api_gateway_rest_api.this.disable_execute_api_endpoint == false
    error_message = "Con false el endpoint execute-api debe quedar habilitado"
  }
  assert {
    condition     = aws_api_gateway_deployment.this.triggers["disable_execute_api_endpoint"] == "false"
    error_message = "false tambien es un valor explicito: debe reflejarse en triggers"
  }
}
