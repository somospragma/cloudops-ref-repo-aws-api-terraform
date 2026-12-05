# Funcionalidad nueva: method_settings.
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

run "a_sin_method_settings_no_crea_recursos" {
  providers = { aws.project = aws.project }

  assert {
    condition     = length(aws_api_gateway_method_settings.this) == 0
    error_message = "Con method_settings = {} (por defecto) no debe crearse ningun aws_api_gateway_method_settings"
  }
}

run "b_ajustes_global_y_por_metodo" {
  providers = { aws.project = aws.project }

  variables {
    method_settings = {
      all = {
        metrics_enabled        = true
        logging_level          = "ERROR"
        data_trace_enabled     = false
        throttling_rate_limit  = 100
        throttling_burst_limit = 50
      }
      write = {
        method_path            = "orders/POST"
        metrics_enabled        = true
        logging_level          = "ERROR"
        throttling_rate_limit  = 5
        throttling_burst_limit = 10
        data_trace_enabled     = true
      }
    }
  }

  assert {
    condition     = toset(keys(aws_api_gateway_method_settings.this)) == toset(["all", "write"])
    error_message = "Las claves de for_each deben ser las del mapa method_settings"
  }
  assert {
    condition     = aws_api_gateway_method_settings.this["all"].method_path == "*/*"
    error_message = "method_path por defecto debe ser */*"
  }
  assert {
    condition     = aws_api_gateway_method_settings.this["write"].method_path == "orders/POST"
    error_message = "method_path explicito no respetado"
  }
  assert {
    condition     = aws_api_gateway_method_settings.this["all"].stage_name == "dev" && aws_api_gateway_method_settings.this["write"].stage_name == "dev"
    error_message = "Los ajustes deben aplicarse al stage del modulo"
  }
  assert {
    condition = (
      aws_api_gateway_method_settings.this["all"].settings[0].metrics_enabled == true
      && aws_api_gateway_method_settings.this["all"].settings[0].logging_level == "ERROR"
      && aws_api_gateway_method_settings.this["all"].settings[0].data_trace_enabled == false
      && aws_api_gateway_method_settings.this["all"].settings[0].throttling_rate_limit == 100
      && aws_api_gateway_method_settings.this["all"].settings[0].throttling_burst_limit == 50
    )
    error_message = "Atributos del ajuste global no propagados"
  }
  assert {
    condition = (
      aws_api_gateway_method_settings.this["write"].settings[0].throttling_rate_limit == 5
      && aws_api_gateway_method_settings.this["write"].settings[0].throttling_burst_limit == 10
      && aws_api_gateway_method_settings.this["write"].settings[0].data_trace_enabled == true
      && aws_api_gateway_method_settings.this["write"].settings[0].metrics_enabled == true
      && aws_api_gateway_method_settings.this["write"].settings[0].logging_level == "ERROR"
    )
    error_message = "Atributos del ajuste por metodo no propagados"
  }
}

run "c_method_path_duplicado_se_rechaza" {
  providers = { aws.project = aws.project }
  command   = plan

  variables {
    method_settings = {
      a = { method_path = "orders/GET", metrics_enabled = true }
      b = { method_path = "orders/GET", metrics_enabled = false }
    }
  }

  expect_failures = [var.method_settings]
}

run "d_method_path_por_defecto_duplicado_se_rechaza" {
  providers = { aws.project = aws.project }
  command   = plan

  variables {
    method_settings = {
      a = { metrics_enabled = true }
      b = { method_path = "*/*", metrics_enabled = false }
    }
  }

  expect_failures = [var.method_settings]
}
