# Estrategia de ramificación

Modelo **Git Flow** adaptado. Ninguna rama se modifica con `push` directo: todo cambio entra por **Pull Request** revisado y aprobado por el otro integrante.

## Ramas permanentes

| Rama | Propósito | Nace de | Se integra en | Quién puede desplegar |
|---|---|---|---|---|
| `main` | Código en estado de entrega. Cada punto de la historia es una versión publicable y etiquetada. | — | — | No despliega |
| `develop` | Rama de integración. Acumula el trabajo terminado de todo el equipo. | `main` | `release/*` | Única rama autorizada a desplegar a `production` |

## Ramas temporales

| Rama | Propósito | Nace de | Se integra en | Se elimina al cerrar |
|---|---|---|---|---|
| `feature/*` | Una funcionalidad nueva. Una rama por tarea y por integrante. | `develop` | `develop` | Sí |
| `release/*` | Prepara una versión: fija el número en `package.json` y permite la validación final antes de entregar. No admite funcionalidades nuevas. | `develop` | `main` (y el tag) | Sí |
| `hotfix/*` | Corrección urgente sobre lo ya entregado, sin esperar el siguiente ciclo. | `main` | `main` **y** `develop` | Sí |
| `fix/*` | Corrección de un defecto detectado durante el desarrollo, no urgente. | `develop` | `develop` | Sí |
| `docs/*` | Cambios solo de documentación o evidencias. | `develop` o `main` | Su origen | Sí |

## Flujo de una funcionalidad

```
develop ──▶ feature/mi-funcionalidad ──PR + aprobación──▶ develop ──▶ pipeline ──▶ production
```

## Flujo de una versión

```
develop ──▶ release/1.1.0 ──PR + aprobación──▶ main ──▶ tag v1.1.0
```

La rama `release/*` existe para congelar el alcance: mientras se valida la versión, `develop` sigue recibiendo trabajo que entrará en la siguiente.

## Flujo de un hotfix

```
main ──▶ hotfix/1.1.1-descripcion ──PR──▶ main ──▶ tag v1.1.1
                                     └───PR──▶ develop   (para no perder la corrección)
```

El hotfix nace de `main`, no de `develop`, porque corrige lo que ya está entregado y no debe arrastrar trabajo todavía sin validar. El segundo PR hacia `develop` es obligatorio: sin él, la siguiente versión reintroduciría el defecto.

## Versionado

Se aplica **Semantic Versioning** (`MAJOR.MINOR.PATCH`):

- **MAJOR**: cambios incompatibles con la versión anterior.
- **MINOR**: funcionalidad nueva compatible hacia atrás. Nace de un `release/*`.
- **PATCH**: corrección compatible. Nace de un `hotfix/*`.

Cada integración a `main` se etiqueta (`v1.1.0`, `v1.1.1`), de modo que el tag, el commit y la imagen publicada en Docker Hub apuntan al mismo punto de la historia.
