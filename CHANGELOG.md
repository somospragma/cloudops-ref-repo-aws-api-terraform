# Changelog

Todas las versiones notables de este módulo se documentan en este archivo.
El formato sigue [Keep a Changelog](https://keepachangelog.com/) y el módulo
usa [Semantic Versioning](https://semver.org/).

## [Unreleased]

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
