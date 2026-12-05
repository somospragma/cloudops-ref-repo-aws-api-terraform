# Changelog

Todas las versiones notables de este módulo se documentan en este archivo.
El formato sigue [Keep a Changelog](https://keepachangelog.com/) y el módulo
usa [Semantic Versioning](https://semver.org/).

## [Unreleased]

Este bloque apila dos cambios sobre `main`: `disable_execute_api_endpoint` (1.2.0, ver más abajo) y `method_settings` (1.3.0, apilado sobre el anterior).

### 1.3.0 propuesto

#### Added
- **`method_settings`** (`map(object)`, default `{}`): crea un `aws_api_gateway_method_settings` por entrada sobre
  el stage del módulo (logs de ejecución, métricas, data trace y throttling). `method_path` vale `*/*` por defecto.
  Dos entradas con el mismo `method_path` se rechazan al validar. La caché por método no está soportada.
- Pruebas con `terraform test` y `mock_provider` (`tests/method_settings.tftest.hcl`).

#### Compatibilidad
- Con `method_settings = {}` (por defecto) el módulo genera los mismos recursos, nombres físicos, claves y atributos;
  no cambia `triggers` (sin redeploy). No cambian `required_version` ni las versiones mínimas de los providers
  (los atributos de `settings` existen en el provider desde 4.31.0; verificado leyendo su código).

### 1.2.0 propuesto

Versión propuesta: 1.2.0 (minor, funcionalidad nueva opcional).

### Added
- **`disable_execute_api_endpoint`** (`bool`, default `null`): permite cerrar el
  endpoint por defecto `execute-api` del API cuando se publica solo por su dominio
  propio. Con `null` el atributo no se envía y el plan no cambia.
- Pruebas con `terraform test` y `mock_provider` en `tests/` (retrocompatibilidad
  y funcionalidad nueva).

### Compatibilidad
- Activar o cambiar la variable (o volver a `null`) genera un nuevo deployment, porque AWS solo aplica el cambio tras
  redesplegar; con `null` la clave no se agrega a `triggers` y no hay redeploy.
- Retrocompatible: sin la variable nueva el módulo genera los mismos recursos,
  nombres físicos, claves y atributos que `v1.1.0`. No cambian `required_version`
  ni las versiones mínimas de los providers.
