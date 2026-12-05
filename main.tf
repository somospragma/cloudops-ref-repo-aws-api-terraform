# Crea el API Gateway con el tipo de endpoint seleccionado
resource "aws_api_gateway_rest_api" "this" {
  provider    = aws.project
  name        = "${var.project}-${var.client}-${var.environment}-api-${var.application}-${var.functionality}"
  description = "API Gateway"
  body        = data.template_file.api_template.rendered

  # OPCIONAL: con true se cierra el endpoint por defecto https://{id}.execute-api.{region}.amazonaws.com
  # (el API solo se invoca por su dominio propio). Con null (por defecto) no se envía el atributo
  # y la configuración del API en AWS queda como estaba.
  disable_execute_api_endpoint = var.disable_execute_api_endpoint

  endpoint_configuration {
    types            = [upper(var.endpoint_type)]
    vpc_endpoint_ids = upper(var.endpoint_type) == "PRIVATE" ? [var.private_api_vpce] : null
  }
}

# Despliega el API Gateway en un stage
resource "aws_api_gateway_deployment" "this" {
  provider    = aws.project
  rest_api_id = aws_api_gateway_rest_api.this.id
  
  triggers = merge(
    {
      # Solo redespliega cuando cambia la definición del API
      redeployment = sha1(jsonencode(aws_api_gateway_rest_api.this.body))
    },
    # OPCIONAL: cerrar o abrir execute-api solo se aplica en AWS tras redesplegar. Con null no se agrega
    # la clave (el plan no cambia). No usar el atributo del REST API: es Computed y redesplegaría a todos.
    { for k, v in { disable_execute_api_endpoint = var.disable_execute_api_endpoint } : k => tostring(v) if v != null },
  )

  lifecycle {
    create_before_destroy = true
  }

  depends_on = [aws_api_gateway_rest_api.this]
}

resource "aws_api_gateway_stage" "stage" {
  provider      = aws.project
  deployment_id = aws_api_gateway_deployment.this.id
  rest_api_id   = aws_api_gateway_rest_api.this.id
  stage_name    = var.stage_name

  # OPCIONAL: logs de acceso del stage (IP, método, ruta, estado). Sin 'access_log' no se crea el bloque.
  # El rol de CloudWatch a nivel de cuenta de API Gateway debe estar configurado en la cuenta y región.
  dynamic "access_log_settings" {
    for_each = var.access_log != null ? [var.access_log] : []
    content {
      destination_arn = access_log_settings.value.destination_arn
      format          = access_log_settings.value.format
    }
  }

  tags = merge(
    var.common_tags,
    { Name = "${var.project}-${var.client}-${var.environment}-api-${var.application}-${var.functionality}" },
  )
}

# Custom Domain Name
resource "aws_api_gateway_domain_name" "this" {
  count                    = var.custom_domain_name != null ? 1 : 0
  provider                 = aws.project
  domain_name              = var.custom_domain_name
  certificate_arn          = upper(var.endpoint_type) == "EDGE" ? var.certificate_arn : null
  regional_certificate_arn = upper(var.endpoint_type) == "REGIONAL" ? var.certificate_arn : null

  endpoint_configuration {
    types = [upper(var.endpoint_type)]
  }

  tags = merge(
    var.common_tags,
    { Name = "${var.project}-${var.client}-${var.environment}-api-${var.application}-${var.functionality}-domain" },
  )
}

# Base Path Mapping
resource "aws_api_gateway_base_path_mapping" "this" {
  count       = var.custom_domain_name != null ? 1 : 0
  provider    = aws.project
  api_id      = aws_api_gateway_rest_api.this.id
  # Referencia al stage (no a var.stage_name): garantiza que el método se cree después del stage.
  stage_name  = aws_api_gateway_stage.stage.stage_name
  domain_name = aws_api_gateway_domain_name.this[0].domain_name
}

# OPCIONAL: ajustes de métodos del stage (logs de ejecución, métricas, throttling).
# Sin 'method_settings' no se crea ningún recurso.
# logging_level distinto de OFF requiere el rol de CloudWatch a nivel de cuenta y región (aws_api_gateway_account).
resource "aws_api_gateway_method_settings" "this" {
  for_each    = var.method_settings
  provider    = aws.project
  rest_api_id = aws_api_gateway_rest_api.this.id
  # Referencia al stage (no a var.stage_name): garantiza que el método se cree después del stage.
  stage_name  = aws_api_gateway_stage.stage.stage_name
  method_path = each.value.method_path

  settings {
    metrics_enabled                            = each.value.metrics_enabled
    logging_level                              = each.value.logging_level
    data_trace_enabled                         = each.value.data_trace_enabled
    throttling_rate_limit                      = each.value.throttling_rate_limit
    throttling_burst_limit                     = each.value.throttling_burst_limit
  }
}
