variable "common_tags" {
  type = map(string)
}

variable "aws_region" {
  type = string
}

variable "environment" {
  type = string
}

variable "client" {
  type = string
}

variable "project" {
  type = string  
}

variable "application" {
  type = string  
}

variable "functionality" {
  type = string  
}

variable "lambda_name" {
  type = string  
}

variable "stage_name" {
  type = string  
}

variable "api_template" {
  description = "path of API template swagger file"
}

variable "api_template_vars" {
  description = "parameters for swagger file template"
}

variable "endpoint_type" {
  description = "Tipo de endpoint del API Gateway: PRIVATE, REGIONAL o EDGE"
  type        = string
  default     = "REGIONAL"
}

variable "private_api_vpce" {
  description = "ID del VPC Endpoint autorizado para acceder a la API privada"
  type        = string
  # Debes asignar un valor si usas endpoint_type = "PRIVATE"
}

variable "custom_domain_name" {
  description = "Custom domain name for API Gateway"
  type        = string
  default     = null
}

variable "certificate_arn" {
  description = "ACM certificate ARN for custom domain"
  type        = string
  default     = null
}

variable "access_log" {
  description = <<EOF
Logs de acceso del stage (opcional). Con null (por defecto) no se habilitan.
- destination_arn: ARN del log group de CloudWatch Logs (sin el sufijo :*).
- format: formato del log en JSON. Por defecto incluye método, IP de origen, ID de petición, hora, ruta, tamaño y estado.
EOF
  type = object({
    destination_arn = string
    format          = optional(string, "{\"httpMethod\":\"$context.httpMethod\",\"ip\":\"$context.identity.sourceIp\",\"requestId\":\"$context.requestId\",\"requestTime\":\"$context.requestTime\",\"resourcePath\":\"$context.resourcePath\",\"responseLength\":\"$context.responseLength\",\"status\":\"$context.status\"}")
  })
  default = null

  validation {
    condition     = var.access_log == null ? true : can(regex("^arn:aws[a-z-]*:logs:[a-z0-9-]+:[0-9]{12}:log-group:[^:*]+$", var.access_log.destination_arn))
    error_message = "access_log.destination_arn debe ser el ARN de un log group de CloudWatch Logs, sin el sufijo ':*' (arn:aws:logs:<region>:<cuenta>:log-group:<nombre>)."
  }
}

variable "disable_execute_api_endpoint" {
  description = <<EOF
Deshabilita el endpoint por defecto del API (https://{id}.execute-api.{region}.amazonaws.com) (opcional).
- null (por defecto): no se envía el atributo; el módulo no cambia el valor que tenga el API.
- true: el API solo se invoca por su dominio propio (custom domain). Sin un dominio propio mapeado al stage el API queda inaccesible.
- false: mantiene habilitado el endpoint por defecto.
EOF
  type        = bool
  default     = null
}

variable "method_settings" {
  description = <<EOF
Ajustes de métodos del stage (opcional). Con {} (por defecto) no se crea ningún recurso.
Clave: nombre libre del ajuste. Valor:
- method_path: "*/*" (todos los métodos, por defecto) o "{recurso}/{MÉTODO}", por ejemplo "orders/GET".
- metrics_enabled, logging_level (OFF, ERROR o INFO), data_trace_enabled.
- throttling_rate_limit, throttling_burst_limit.
Los atributos null no se envían, salvo throttling: si no se define, el provider envía -1 (sin límite a nivel de método).
Aviso: con un ajuste para un método concreto, API Gateway podría no heredar los valores de "*/*" para ese método
(no lo verificamos): repetí en él los atributos que quieras conservar.
EOF
  type = map(object({
    method_path            = optional(string, "*/*")
    metrics_enabled        = optional(bool)
    logging_level          = optional(string)
    data_trace_enabled     = optional(bool)
    throttling_rate_limit  = optional(number)
    throttling_burst_limit = optional(number)
  }))
  default  = {}
  nullable = false

  validation {
    condition     = length(distinct([for v in values(var.method_settings) : v.method_path])) == length(var.method_settings)
    error_message = "Cada entrada de method_settings debe tener un method_path distinto: dos ajustes sobre el mismo método se pisarían entre sí."
  }
}
