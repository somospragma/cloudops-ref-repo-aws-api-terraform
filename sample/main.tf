module "api" {
  source = "../"
  
  providers = {
    aws.project = aws.project
  }
  
  aws_region        = var.aws_region
  environment       = var.environment
  common_tags       = var.common_tags

  client            = var.client
  project           = var.project
  application       = var.application 
  functionality     = var.functionality

  lambda_name       = var.lambda_name
  stage_name        = var.stage_name
  api_template      = var.api_template
  api_template_vars = var.api_template_vars
  endpoint_type     = var.endpoint_type
  private_api_vpce  = var.private_api_vpce
  
  custom_domain_name = var.custom_domain_name
  certificate_arn    = var.certificate_arn

  disable_execute_api_endpoint = var.disable_execute_api_endpoint

  method_settings = var.method_settings
}
