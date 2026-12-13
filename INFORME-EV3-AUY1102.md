# Informe técnico: Pipeline CI/CD con GitHub Actions y Docker

**Evaluación Parcial N° 3 · AUY1102 Ciclo de Vida del Software I · Aseguramiento de la Calidad del Software con GitHub y GitHub Actions**

| Dato | Valor |
|---|---|
| Repositorio | [2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR) (público) |
| Repositorio de origen (fork) | [AUY1102-EV2_LO_AR](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV2_LO_AR) |
| Integrantes | **Albert Ruiz**: Parte 1 (Dockerfile, build, pruebas en contenedor, Docker Hub) y análisis con **Snyk** y **Docker Scout** · **Leonardo Ortiz**: **SonarCloud**, **GitHub Advanced Security** y revisión/aprobación de los Pull Requests |
| Fecha | 27-11-2026 (EV3) · 13-12-2026 (ampliación para el Examen Transversal) |
| Ramas | `main` (entrega), `develop` (integración), `feature/*`, `release/*`, `hotfix/*`, `fix/*` y `docs/*` — propósito y uso de cada una en [BRANCHING.md](BRANCHING.md) |
| Imagen publicada | [`ayraserv/auy1102-ev3`](https://hub.docker.com/r/ayraserv/auy1102-ev3/tags) en Docker Hub |
| Versiones | [`v1.1.0`](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/releases/tag/v1.1.0) (release) y [`v1.1.1`](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/releases/tag/v1.1.1) (hotfix), bajo Semantic Versioning |
| Despliegue | Entorno `production` con aprobación manual obligatoria; etiqueta `production` en Docker Hub |

---

## Cómo revisar esta entrega

1. Empiece por la [tabla de resultados](#7-resultados-consolidados): cada requisito enlaza a su evidencia y a su origen en GitHub.
2. La observación sobre el quality gate está en [antes y después](#antes-y-después-de-la-corrección-del-quality-gate).
3. Accesos directos: [ejecuciones de Actions](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions) · [Pull Requests](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pulls?q=is%3Apr+is%3Aclosed) · [Docker Hub](https://hub.docker.com/r/ayraserv/auy1102-ev3/tags) · [Releases](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/releases) · [SonarCloud](https://sonarcloud.io/summary/overall?id=2026-2-AV-AUY1102-Grupo-7_AUY1102-EV3_LO_AR) · [Security](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/security).

> Las páginas de *Security*, *Settings* y los logs de Actions requieren iniciar sesión en GitHub con acceso al repositorio. Los logs de Actions caducan con el tiempo; las capturas de este informe permanecen como respaldo.

---

## Índice

1. [Contexto y objetivo](#1-contexto-y-objetivo)
2. [IE4.1.1 · Componentes de CI/CD](#2-ie411--componentes-de-cicd)
3. [IE4.2.1 · Diseño del pipeline](#3-ie421--diseño-del-pipeline)
4. [IE4.3.1 · Implementación del pipeline](#4-ie431--implementación-del-pipeline)
   - [4.1 Parte 1: Docker y GitHub Actions](#41-parte-1-docker-y-github-actions)
   - [4.2 Parte 2: Análisis de código y seguridad](#42-parte-2-análisis-de-código-y-seguridad)
   - [4.3 Compuerta de calidad](#43-compuerta-de-calidad-y-corte-del-despliegue)
   - [4.4 Ramificación, versionado y despliegue continuo](#44-ramificación-versionado-semántico-y-despliegue-continuo)
5. [Trabajo colaborativo](#5-trabajo-colaborativo)
6. [Problemas encontrados y cómo se resolvieron](#6-problemas-encontrados-y-cómo-se-resolvieron)
7. [Resultados consolidados](#7-resultados-consolidados)
8. [Consideraciones éticas, riesgos residuales y recomendaciones](#8-consideraciones-éticas-riesgos-residuales-y-recomendaciones)
9. [Conclusiones](#9-conclusiones)
10. [Anexos](#10-anexos)

---

## 1. Contexto y objetivo

La evaluación pide construir, sobre un fork del repositorio indicado, un **pipeline de Integración Continua y Despliegue Continuo** que:

- **Parte 1:** dockerice la aplicación, ejecute las pruebas unitarias **dentro del contenedor** y publique la imagen en **Docker Hub** solo si las pruebas pasan. Se dispara en cada *push* a `develop` y en cada *pull request* a `main`.
- **Parte 2:** integre **SonarCloud**, **Snyk**, **GitHub Advanced Security** (análisis de dependencias y escaneo de secretos) y **Docker Scout**, y **interrumpa el despliegue** si se detectan problemas críticos de seguridad o calidad.

El código base es una librería TypeScript de *value objects* con pruebas Jest, la misma de la EV2.

## 2. IE4.1.1 · Componentes de CI/CD

| Componente | Qué es | Cómo se usa en este trabajo |
|---|---|---|
| **Integración Continua (CI)** | Cada cambio se compila y prueba automáticamente al integrarse. | Job `Build Docker y pruebas unitarias`: construye la imagen y corre Jest dentro del contenedor. |
| **Entrega/Despliegue Continuo (CD)** | La versión validada se publica sin pasos manuales. | Job `Publicar en Docker Hub`, que solo corre tras pasar la compuerta. |
| **Pipeline como código** | El flujo vive versionado en el repositorio. | `.github/workflows/ci-cd.yml` más los workflows reutilizables `sonarcloud.yml` y `ghas.yml`. |
| **Contenedor / Docker** | Empaqueta la app con su entorno para que sea reproducible. | `Dockerfile` multi-etapa (`base`, `test`, `build`, `runtime`). |
| **Registro de imágenes** | Almacena las imágenes versionadas. | Docker Hub (`latest` y etiqueta con el SHA del commit). |
| **Análisis estático (SAST)** | Revisa el código sin ejecutarlo. | SonarCloud, Snyk Code y CodeQL. |
| **Análisis de dependencias (SCA)** | Busca CVE en librerías. | Snyk Open Source, *dependency-review* y Dependabot. |
| **Análisis de imágenes** | Busca CVE en la imagen final. | Docker Scout. |
| **Escaneo de secretos** | Detecta credenciales en el código. | TruffleHog en el pipeline y *Secret scanning* con *Push protection* de GitHub. |
| **Quality gate** | Criterio automático de aprobación. | Job `Quality gate` más el gate propio de SonarCloud. |
| **Secretos del pipeline** | Credenciales fuera del código. | *GitHub Actions secrets*: `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`, `SNYK_TOKEN`, `SONAR_TOKEN`. |

**Integridad del código y consideraciones éticas:** ninguna credencial se escribe en el repositorio (se inyectan como *secrets*), las acciones de terceros se fijan por SHA de commit para evitar ataques a la cadena de suministro, los PRs pasan por revisión cruzada y los problemas detectados se corrigen en vez de ocultarse o silenciarse (sección 8).

## 3. IE4.2.1 · Diseño del pipeline

### 3.1 Disparadores

```yaml
on:
  push:
    branches: [develop]
  pull_request:
    branches: [main]
```

- **Push a `develop`:** valida la integración y, si todo pasa, **publica** la imagen.
- **Pull request a `main`:** ejecuta los mismos análisis **sin publicar**, para revisar antes de entregar.

### 3.2 Flujo de trabajo y de ramas

```
feature/* ──PR + revisión cruzada──▶ develop ──push──▶ pipeline completo
                                        │                      │
                                        │                      └──▶ Docker Hub ──▶ production (con aprobación)
                                        │
                                        ├──PR──▶ main ──▶ pipeline completo (sin publicar)
                                        │
                                   release/* ──PR──▶ main ──▶ tag vX.Y.0
                                                      │
                              hotfix/* ◀──nace de─────┘ ──PR──▶ main ──▶ tag vX.Y.Z
                                   └──────────────PR──────────▶ develop
```

El propósito y el uso de cada rama están documentados en [`BRANCHING.md`](BRANCHING.md) y explicados en la [sección 4.4](#44-ramificación-versionado-semántico-y-despliegue-continuo).

### 3.3 Diagrama de jobs

```mermaid
flowchart LR
    A[Build Docker y<br/>pruebas unitarias] --> B[Snyk<br/>SCA + Code]
    A --> C[Docker Scout]
    A --> D[SonarCloud<br/>+ quality gate]
    A --> E[GHAS: dependencias,<br/>secretos, CodeQL]
    B --> G{Quality gate}
    C --> G
    D --> G
    E --> G
    G -- falla algún análisis --> X[Despliegue interrumpido]
    G -- todo OK --> T[Pruebas de aceptación<br/>sobre la imagen]
    T -- alguna falla --> X
    T -- todas pasan + push a develop --> H[Publicar en Docker Hub]
    H --> P{Aprobación manual<br/>del entorno production}
    P -- aprobado --> Z[Promover imagen<br/>a la etiqueta production]
    P -- sin aprobar --> W[El despliegue queda en espera]
```

### 3.4 Decisiones de diseño

| Decisión | Justificación |
|---|---|
| **Dockerfile multi-etapa** con una etapa `test` | Permite ejecutar las pruebas **dentro del contenedor** con las mismas dependencias que la imagen y publicar una imagen final mínima y sin herramientas de desarrollo. |
| Análisis **en paralelo** tras el build | Reduce el tiempo total (~2 min 40 s) y aísla las fallas de cada herramienta. |
| **Workflows reutilizables** (`workflow_call`) para SonarCloud y GHAS | Separan el trabajo de cada integrante y evitan duplicar lógica. |
| Job `Quality gate` con `if: always()` | Se ejecuta aun si un análisis falló y bloquea el despliegue de forma explícita. `publish` depende de este job. |
| Publicar solo en `push` a `develop` | Los PRs no publican imágenes sin aprobar. |
| Etiquetas `latest` y `<sha-del-commit>` | Trazabilidad: cada imagen se asocia a un commit. |
| Acciones fijadas por **SHA** | Evita que una etiqueta mutable ejecute código no revisado (regla `S7637` de SonarCloud). |
| **Permisos mínimos por job** | Reduce el impacto de un compromiso del *token* del workflow. |
| Umbral **critical** en Snyk y Docker Scout | Interrumpe el despliegue ante lo más grave sin bloquear por ruido. |

## 4. IE4.3.1 · Implementación del pipeline

Archivos principales:

| Archivo | Contenido |
|---|---|
| [`Dockerfile`](Dockerfile) | Imagen multi-etapa sobre `node:24.22.2-alpine3.24`. |
| [`.dockerignore`](.dockerignore) | Excluye `.git`, `node_modules`, `.npmrc`, `credentials.yml`, etc. |
| [`.github/workflows/ci-cd.yml`](.github/workflows/ci-cd.yml) | Orquestación: build, tests, Snyk, Scout, gate y publicación. |
| [`.github/workflows/sonarcloud.yml`](.github/workflows/sonarcloud.yml) | SonarCloud con cobertura y quality gate. |
| [`.github/workflows/ghas.yml`](.github/workflows/ghas.yml) | Dependency review, TruffleHog y CodeQL. |
| [`sonar-project.properties`](sonar-project.properties) | Organización `2026-2-av-auy1102-grupo-7`, proyecto `2026-2-AV-AUY1102-Grupo-7_AUY1102-EV3_LO_AR`. |

### 4.1 Parte 1: Docker y GitHub Actions

**Fork y repositorio.** Se hizo fork de `AUY1102-EV2_LO_AR` con el nombre `AUY1102-EV3_LO_AR` y se transfirió a la organización del grupo. Es **público**. Se crearon las ramas `main` y `develop`.

**Dockerfile** (etapas):

```dockerfile
FROM node:24.22.2-alpine3.24 AS base      # dependencias (npm ci)
FROM base AS test                         # CMD npm run test:coverage
FROM base AS build                        # npm run build (tsc)
FROM node:24.22.2-alpine3.24 AS runtime   # apk upgrade, npm ci --omit=dev, USER node
```

**Pasos automatizados** (job `build-and-test`):

1. Construcción de la imagen de pruebas (`target: test`) con caché de GitHub Actions.
2. **Ejecución de las pruebas unitarias dentro del contenedor:** `docker run --rm auy1102-ev3:test`.
3. Construcción de la imagen final (`target: runtime`).
4. Publicación en Docker Hub (job `publish`), solo si pasó la compuerta y el evento es *push* a `develop`.

<a id="fig-1"></a>

![Pruebas unitarias dentro del contenedor](docs/evidencias/ev3/albert/03-pruebas-en-contenedor.png)
_Figura 1. `docker run` de la imagen `test`: 11 suites en PASS (21 pruebas) con cobertura, ejecutadas dentro del contenedor._

🔗 **Ver en GitHub / origen:** [Log de las pruebas dentro del contenedor](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/45937376352/job/140303600521)

<a id="fig-2"></a>

![Pipeline en develop, exitoso](docs/evidencias/ev3/albert/02-pipeline-develop-ok.png)
_Figura 2. Ejecución del pipeline en `develop` tras el merge del PR #11: 8 jobs pasan y 1 se omite (`dependency-review`, que solo aplica a PRs) y `Publicar en Docker Hub` termina en 26 s._

🔗 **Ver en GitHub / origen:** [Ejecución del pipeline](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/45937376352)

<a id="fig-3"></a>

![Imagen publicada en Docker Hub](docs/evidencias/ev3/albert/05-docker-hub-imagen-publicada.png)
_Figura 3. Imagen `ayraserv/auy1102-ev3` publicada en Docker Hub con las etiquetas `latest` y el SHA del commit `bffb180…`._

🔗 **Ver en GitHub / origen:** [Imagen y etiquetas en Docker Hub](https://hub.docker.com/r/ayraserv/auy1102-ev3/tags)

<a id="fig-3b"></a>

![Secretos de GitHub Actions del repositorio](docs/evidencias/ev3/albert/07-secretos-actions.webp)
_Figura 3b. Secretos del repositorio (*Settings → Secrets and variables → Actions*): `DOCKERHUB_TOKEN`, `DOCKERHUB_USERNAME`, `SNYK_TOKEN` y `SONAR_TOKEN`. Solo se ven los nombres; los valores no se muestran ni están en el código._

🔗 **Ver en GitHub / origen:** [Secretos de GitHub Actions](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/settings/secrets/actions)

### 4.2 Parte 2: Análisis de código y seguridad

#### SonarCloud (Leonardo)

- Proyecto importado en la organización del grupo y con el *Automatic Analysis* **desactivado** para que el análisis lo haga el pipeline.
- Job `sonarcloud.yml`: ejecuta Jest con cobertura `lcov`, lanza el análisis (`sonarqube-scan-action`) y verifica el *quality gate* (`sonarqube-quality-gate-action`).

<a id="fig-4"></a>

![SonarCloud: quality gate del PR #12](docs/evidencias/ev3/leonardo/01-sonarcloud-pr12-quality-gate.png)
_Figura 4. PR #12 (`develop` → `main`): **Quality gate Passed**, 0 issues nuevos, cobertura 83,33 % en código nuevo (exigido ≥ 80 %), 0,0 % de duplicación._

🔗 **Ver en GitHub / origen:** [Análisis del PR #12 en SonarCloud](https://sonarcloud.io/summary/new_code?id=2026-2-AV-AUY1102-Grupo-7_AUY1102-EV3_LO_AR&pullRequest=12) · [Proyecto](https://sonarcloud.io/summary/overall?id=2026-2-AV-AUY1102-Grupo-7_AUY1102-EV3_LO_AR)

#### Snyk (Albert)

- Job `snyk`: instala dependencias y ejecuta `snyk test --severity-threshold=critical` (*Open Source*, SCA) y `snyk code test --severity-threshold=critical` (*Code*, análisis estático). Usa el secreto `SNYK_TOKEN`.
- Se habilitó **Snyk Code** en la organización de Snyk (en la EV2 estaba deshabilitado y daba el error `SNYK-CODE-0005`).
- Resultado en `develop`: job **Snyk en verde** (Figura 2). Los hallazgos que Snyk Code encontró en las ejecuciones previas se corrigieron (sección 6).

🔗 **Ver en GitHub:** [Job de Snyk](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/45937376352/job/140303881831) (Snyk no ofrece un panel público para estas ejecuciones).

#### GitHub Advanced Security (Leonardo)

Workflow `ghas.yml`, invocado desde el pipeline:

| Job | Función | Resultado |
|---|---|---|
| `dependency-review` | **Análisis de dependencias** en PRs: bloquea dependencias con vulnerabilidades críticas. | OK en el PR #12 |
| `secret-scanning` | **Escaneo de secretos** con TruffleHog (verificados y desconocidos). | OK |
| `codeql` | Análisis estático de JavaScript/TypeScript, con resultados en la pestaña *Security*. | OK |

Además, en el repositorio se activaron *Dependabot alerts*, *Dependabot security updates*, **Secret scanning** y **Push protection**. Estado al 27-11-2026:

| Función de GHAS | Estado |
|---|---|
| Alertas de *code scanning* (CodeQL) | **0** abiertas |
| Alertas de *secret scanning* | **0** abiertas |
| Alertas de Dependabot | 28 abiertas (10 *high*, 14 *medium*, 4 *low*); **27 son de dependencias de desarrollo** y 1 de runtime |

🔗 **Ver estado actual:** [Code scanning](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/security/code-scanning?query=is%3Aopen+branch%3Adevelop) · [Secret scanning](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/security/secret-scanning) · [Dependabot](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/security/dependabot). Las cifras de la tabla son del 27-11-2026; los enlaces muestran el estado al momento de abrirlos.

<a id="fig-4b"></a>

![Code scanning de la rama develop sin alertas](docs/evidencias/ev3/albert/08-code-scanning-develop-0-alertas.webp)
_Figura 4b. Pestaña *Security and quality → Code scanning* con el filtro `is:open branch:develop`: **0 alertas abiertas y 0 cerradas** tras los análisis de CodeQL._

🔗 **Ver en GitHub / origen:** [Code scanning en `develop`](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/security/code-scanning?query=is%3Aopen+branch%3Adevelop)

#### Docker Scout (Albert)

- Job `docker-scout`: construye la imagen final y ejecuta `docker/scout-action` con `command: cves`, `only-severities: critical` y `exit-code: true` (falla si hay CVE críticos). Se autentica con Docker Hub.

<a id="fig-5"></a>

![Docker Scout: 0 vulnerabilidades](docs/evidencias/ev3/albert/04-docker-scout-0-vulnerabilidades.png)
_Figura 5. Docker Scout sobre `auy1102-ev3:scan`: **0C · 0H · 0M · 0L** en 191 paquetes (imagen de 66 MB)._

🔗 **Ver en GitHub / origen:** [Log de Docker Scout](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/45937376352/job/140303881871)

### 4.3 Compuerta de calidad y corte del despliegue

El job `Quality gate` revisa el resultado del build y de Snyk, Docker Scout, SonarCloud y GHAS, e **informa la causa correcta** del corte:

| Situación | Mensaje del job | ¿Publica? |
|---|---|---|
| Falla el build o las pruebas | *Fallo de build o pruebas*: los análisis no se ejecutaron y el quality gate **no pudo evaluarse** | No |
| Build y pruebas OK, falla un análisis | *Quality gate rechazado*: nombra el análisis que no pasó | No |
| Todo correcto | *Quality gate aprobado* | Sí (en push a `develop`) |

```yaml
quality-gate:
  needs: [build-and-test, snyk, docker-scout, sonarcloud, ghas]
  if: always()
  # 1) si build-and-test != success -> error "Fallo de build o pruebas"
  # 2) si algún análisis != success  -> error "Quality gate rechazado" (nombra cuál)
publish:
  needs: [build-and-test, quality-gate]   # no corre si el gate falla
```

#### Antes y después de la corrección del quality gate

> **Observación de la docente:** la evidencia anterior del corte correspondía en realidad a un fallo de **build/pruebas**; los análisis ni siquiera se ejecutaron, pero el job informaba un problema de seguridad o calidad.

| | Antes | Después |
|---|---|---|
| Causa real del corte | Falla el build/pruebas | Docker Scout detecta un CVE crítico |
| Análisis de seguridad | No se ejecutaron (`skipped`) | Se ejecutaron |
| Mensaje del job | "Problemas criticos de seguridad o calidad: despliegue interrumpido" (**incorrecto**) | Según la causa: "Fallo de build o pruebas" ([Fig. 6e](#fig-6e)) o "Quality gate rechazado", nombrando el análisis ([Fig. 6b](#fig-6b)) |
| Publicación en Docker Hub | Omitida | Omitida |

**Antes.** Primera ejecución en `develop` (PR #8), con el mensaje erróneo:

<a id="fig-6a"></a>

![Antes: el build falla pero el quality gate informa un problema de seguridad](docs/evidencias/ev3/albert/10-antes-mensaje-erroneo.png)
_Figura 6a (antes). `Build Docker y pruebas unitarias` falla, los análisis quedan omitidos y aun así la anotación del `Quality gate` dice "Problemas criticos de seguridad o calidad"._

🔗 **Ver en GitHub / origen:** [Ejecución con el mensaje erróneo](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/45933335910)

**Después.** Demostración controlada del corte (PR #18): se quitó temporalmente el parche `apk upgrade` del `Dockerfile`, de modo que el código compilara y las pruebas pasaran, pero la imagen quedara con una vulnerabilidad crítica real. Resultado de la ejecución en `develop`:

- `Build Docker y pruebas unitarias`: **correcto**.
- `Docker Scout`: **falla** por `CVE-2026-4738` (**CRITICAL**, paquete `zlib` de Alpine).
- `Quality gate`: **rechazado**, nombrando el análisis que no pasó.
- `Publicar en Docker Hub`: **omitido**; en Docker Hub no existe una imagen del commit `367aad5`.

<a id="fig-6b"></a>

![Quality gate rechaza el despliegue por un CVE crítico](docs/evidencias/ev3/albert/09-gate-rechaza-docker-scout.png)
_Figura 6b (después). Build en verde, Docker Scout en rojo, `Quality gate` rechazado con el mensaje correcto y `Publicar en Docker Hub` omitido._

🔗 **Ver en GitHub / origen:** [Ejecución rechazada por el quality gate](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/47470612075) · [Log del quality gate](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/47470612075/job/145518713201)

<a id="fig-6c"></a>

![Log de Docker Scout con el CVE crítico](docs/evidencias/ev3/albert/12-docker-scout-cve-critico.png)
_Figura 6c. Log de Docker Scout: **1C**, `CVE-2026-4738` en `zlib 1.3.2-r1`; versión corregida `1.4-r0`._

🔗 **Ver en GitHub / origen:** [Log de Docker Scout con el CVE](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/47470612075/job/145518335577)

**Restauración.** El parche se repuso con el PR #19 y el pipeline volvió a pasar completo:

<a id="fig-6d"></a>

![Pipeline restaurado y publicado](docs/evidencias/ev3/albert/11-despues-restaurado-publica.png)
_Figura 6d. Ejecución del PR #19 en `develop`: todos los análisis en verde, `Quality gate` aprobado y `Publicar en Docker Hub` ejecutado (commit `57593d4`)._

🔗 **Ver en GitHub / origen:** [Ejecución restaurada y publicada](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/47471127544)

#### El mismo caso de la Figura 6a, ya con el mensaje corregido

La Figura 6a es anterior al PR #17, así que muestra el mensaje antiguo. Para comprobar el mensaje nuevo **en el mismo escenario** (fallan las pruebas, no un análisis), el PR #24 agregó de forma temporal una prueba unitaria que falla a propósito. Resultado de la ejecución en `develop`:

- `Build Docker y pruebas unitarias`: **falla** dentro del contenedor.
- Snyk, Docker Scout, SonarCloud y GHAS: **omitidos**, porque dependen del build.
- `Quality gate`: **"Fallo de build o pruebas"**, aclarando que los análisis no se ejecutaron y que el gate no pudo evaluarse.
- `Publicar en Docker Hub`: **omitido**.

<a id="fig-6e"></a>

![El quality gate informa un fallo de build, no un problema de seguridad](docs/evidencias/ev3/albert/13-gate-fallo-build-mensaje-correcto.png)
_Figura 6e. Mismo escenario que la Figura 6a, ya con el mensaje corregido: el build falla, los análisis quedan omitidos y la anotación del `Quality gate` dice "Fallo de build o pruebas"._

🔗 **Ver en GitHub / origen:** [Ejecución con fallo de pruebas](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/47478485527)

<a id="fig-6f"></a>

![Log del quality gate con el detalle de cada resultado](docs/evidencias/ev3/albert/14-gate-log-fallo-build.png)
_Figura 6f. Log del job: `build=failure snyk=skipped scout=skipped sonar=skipped ghas=skipped` y el mensaje completo. El job distingue la causa real antes de informar._

🔗 **Ver en GitHub / origen:** [Log del quality gate](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/47478485527/job/145543778098)

La prueba de demostración se quitó con el PR #25, que devolvió `develop` a verde.

Las ejecuciones en PRs a `main` también se validan:

<a id="fig-7"></a>

![Checks del PR #12](docs/evidencias/ev3/albert/06-pr12-checks.png)
_Figura 7. PR #12 (`develop` → `main`): los 19 checks del pipeline en PR y en push, todos en verde._

🔗 **Ver en GitHub / origen:** [Checks del PR #12](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/12/checks)

### 4.4 Ramificación, versionado semántico y despliegue continuo

> Esta sección documenta las **Partes 1 y 4** del encargo del Examen Transversal, construidas sobre el mismo pipeline de la EV3.

#### Propósito y uso de cada rama

El repositorio sigue un modelo **Git Flow** adaptado, documentado por completo en [`BRANCHING.md`](BRANCHING.md). Ninguna rama admite `push` directo: todo cambio entra por Pull Request revisado por el otro integrante.

| Rama | Propósito | Nace de | Se integra en |
|---|---|---|---|
| `main` | Código en estado de entrega. Cada punto de su historia es una versión publicable y etiquetada. | — | — |
| `develop` | Integración del trabajo terminado. Única rama autorizada a desplegar a `production`. | `main` | `release/*` |
| `feature/*` | Una funcionalidad nueva, una rama por tarea e integrante. | `develop` | `develop` |
| `release/*` | Prepara una versión: fija el número y permite la validación final. No admite funcionalidades nuevas. | `develop` | `main` + tag |
| `hotfix/*` | Corrección urgente sobre lo ya entregado, sin esperar al siguiente ciclo. | `main` | `main` **y** `develop` |
| `fix/*` | Corrección de un defecto detectado durante el desarrollo, no urgente. | `develop` | `develop` |
| `docs/*` | Cambios solo de documentación o evidencias. | `develop` o `main` | Su origen |

La distinción que importa: **`release/*` congela el alcance** de una versión mientras `develop` sigue recibiendo trabajo para la siguiente; **`hotfix/*` nace de `main`**, no de `develop`, porque corrige lo ya entregado y no debe arrastrar trabajo todavía sin validar. Por eso el hotfix exige un **segundo PR de vuelta a `develop`**: sin él, la versión siguiente reintroduciría el defecto.

#### Flujo de versión ejecutado (`release/1.1.0`)

```
develop ──▶ release/1.1.0 ──PR #28 + aprobación──▶ main ──▶ tag v1.1.0
```

La rama subió la versión de `1.0.0` a `1.1.0` en `package.json` y `package-lock.json` y agregó `BRANCHING.md`. El [PR #28](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/28) fue revisado y fusionado por **Leonardo Ortiz**, y desde `main` se etiquetó la versión.

<a id="fig-8"></a>

![Release v1.1.0 en GitHub](docs/evidencias/ev3/albert/17-release-v1.1.0.png)
_Figura 8. Release `v1.1.0` publicado desde `main`, con el detalle de qué se agregó y por qué el incremento es de MINOR._

🔗 **Ver en GitHub / origen:** [Release v1.1.0](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/releases/tag/v1.1.0)

#### Flujo de hotfix ejecutado (`hotfix/1.1.1-npmrc-token`)

```
main ──▶ hotfix/1.1.1-npmrc-token ──PR #29──▶ main ──▶ tag v1.1.1
                                          └──PR #30──▶ develop
```

El hotfix corrige un problema de seguridad real, no un caso inventado: el archivo `.npmrc` contenía un **token de acceso personal de GitHub en texto plano** apuntando al registro privado `@demo-duoc`. El archivo venía heredado del repositorio plantilla de la asignatura (commit `222eb33`, de 2024) y se arrastró en cada fork. Al ser el repositorio público, la credencial quedaba expuesta.

Se comprobó que eliminarlo era seguro: ninguna dependencia de `package.json` ni del `package-lock.json` pertenece al scope `@demo-duoc`, y no hay referencia a ese registro en el código, el `Dockerfile` ni los workflows. Se eliminó el archivo y se agregó a `.gitignore` para que no vuelva a versionarse.

#### Versionado semántico

Se aplica **Semantic Versioning** (`MAJOR.MINOR.PATCH`). Cada integración a `main` queda etiquetada, de modo que el tag, el commit y la imagen de Docker Hub apuntan al mismo punto de la historia.

| Versión | Tipo de incremento | Motivo |
|---|---|---|
| `v1.1.0` | **MINOR** | Funcionalidad nueva compatible: pruebas de aceptación y despliegue continuo con aprobación. |
| `v1.1.1` | **PATCH** | Corrección compatible, sin cambios de funcionalidad: se elimina la credencial del `.npmrc`. |

Un incremento de **MAJOR** correspondería a un cambio incompatible, por ejemplo eliminar o cambiar la firma de una función exportada por la librería.

#### Pruebas de aceptación antes del despliegue

El script [`scripts/pruebas-aceptacion.sh`](scripts/pruebas-aceptacion.sh) se ejecuta sobre la **imagen de producción ya construida**, no sobre el código fuente, y corre después del quality gate y antes de publicar. Si alguna falla, el despliegue no ocurre.

| Prueba | Qué comprueba | Por qué importa |
|---|---|---|
| **AC1** | El contenedor arranca y el proceso termina sin error. | Detecta una imagen que compila pero no se ejecuta (fue el caso real de `tslib`, sección 6). |
| **AC2** | La librería expone sus 5 exportaciones públicas. | Verifica el contrato de la librería tal como la recibe quien la consume. |
| **AC3** | El contenedor no corre como `root`. | Requisito de seguridad del despliegue; evita que una regresión en el `Dockerfile` pase inadvertida. |

A diferencia de las pruebas unitarias, que validan el código, estas validan **el artefacto que se va a desplegar**.

#### Despliegue continuo con aprobación manual

El job `deploy-production` despliega al entorno `production`, configurado en GitHub con dos controles:

- **Revisores obligatorios**: `ayra-serv` y `leonortizg`. El despliegue queda detenido hasta que una persona lo apruebe.
- **Política de rama de despliegue**: solo `develop` puede desplegar. Una rama de trabajo no puede llegar a producción aunque alguien lo intente.

El despliegue **no reconstruye la imagen**: promueve con la etiqueta `production` exactamente la imagen del commit que ya pasó el quality gate y las pruebas de aceptación. Lo que se validó es, byte por byte, lo que se despliega.

<a id="fig-9"></a>

![El despliegue queda esperando aprobación](docs/evidencias/ev3/albert/15-despliegue-espera-aprobacion.png)
_Figura 9. El pipeline se detiene solo: "production require an approval to start deploying changes". El job `Desplegar a produccion` queda en espera y la imagen no llega a producción._

🔗 **Ver en GitHub / origen:** [Ejecución 49139421917](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/49139421917)

<a id="fig-10"></a>

![Despliegue aprobado y completado](docs/evidencias/ev3/albert/16-despliegue-aprobado-completo.png)
_Figura 10. Tras la aprobación: los 11 jobs en verde, `Desplegar a produccion` incluido, y el registro de auditoría "ayra-serv approved — production" en *Deployment protection rules*._

<a id="fig-11"></a>

![Etiqueta production en Docker Hub](docs/evidencias/ev3/albert/18-docker-hub-tag-production.png)
_Figura 11. La etiqueta `production` en Docker Hub, creada por el job de despliegue a partir de la imagen ya validada._

🔗 **Ver en GitHub / origen:** [Docker Hub · etiquetas](https://hub.docker.com/r/ayraserv/auy1102-ev3/tags)

#### Políticas de revisión en el repositorio

El entorno `production` exige aprobación **del despliegue**. La protección de ramas exige aprobación **del código**, antes de que llegue siquiera a poder desplegarse. Son dos controles distintos y complementarios.

| Regla | `main` | `develop` |
|---|---|---|
| Pull Request obligatorio | Sí | Sí |
| Aprobaciones requeridas | 1 | 1 |
| Las aprobaciones caducan si se añaden commits | Sí | Sí |
| Checks obligatorios antes de fusionar | `Build Docker y pruebas unitarias` y `Quality gate` | — |
| Conversaciones resueltas antes de fusionar | Sí | Sí |
| `force push` | Bloqueado | Bloqueado |
| Eliminación de la rama | Bloqueada | Bloqueada |

`develop` no exige checks obligatorios por una razón técnica: el pipeline se dispara en *push* a `develop` y en *pull request* a `main`, no en PRs hacia `develop`. Exigir allí un check que nunca se ejecuta bloquearía toda fusión de forma permanente. La validación de `develop` ocurre igual, en el push posterior a la fusión, y es la que habilita o impide el despliegue.

<a id="fig-12"></a>

![Ramas protegidas](docs/evidencias/ev3/albert/19-ramas-protegidas.png)
_Figura 12. `main` y `develop` muestran el distintivo de rama protegida; las ramas de trabajo no lo tienen._

🔗 **Ver en GitHub / origen:** [Ramas del repositorio](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/branches)

#### Qué hace seguro a este despliegue

| Control | Qué impide |
|---|---|
| Quality gate | Que se despliegue código con fallas de build, pruebas, calidad o seguridad. |
| Pruebas de aceptación sobre la imagen | Que se despliegue un artefacto que no arranca o no cumple su contrato. |
| Aprobación manual del entorno | Que un despliegue a producción ocurra sin que una persona responsable lo autorice. |
| Política de rama del entorno | Que una rama no validada alcance producción. |
| Promoción de la imagen ya validada | Que lo desplegado sea distinto de lo probado. |
| Contenedor sin privilegios (`USER node`) | Que una vulnerabilidad de la aplicación se convierta en control total del contenedor. |
| Protección de ramas (PR + aprobación + checks) | Que un cambio llegue a `main` o `develop` sin revisión de otra persona. |

## 5. Trabajo colaborativo

Cada integrante tuvo responsabilidades distintas. Todo cambio entró por **Pull Request revisado y fusionado por Leonardo**, con aprobación registrada.

| Responsable | Actividad |
|---|---|
| **Albert Ruiz** | Fork y repositorio; Dockerfile multi-etapa y `.dockerignore`; `ci-cd.yml` (build, pruebas en contenedor, Snyk, Docker Scout, quality gate y publicación en Docker Hub); creación del token de Docker Hub; habilitación de Snyk Code; corrección de los hallazgos (sección 6); estrategia de ramificación documentada en `BRANCHING.md`; pruebas de aceptación sobre la imagen; entorno `production` con aprobación manual y job de despliegue; hotfix de seguridad del `.npmrc`. |
| **Leonardo Ortiz** | Integración de **SonarCloud** (proyecto, token, quality gate) y **GitHub Advanced Security** (workflows reutilizables `sonarcloud.yml` y `ghas.yml`); **revisión, aprobación y merge** de los PRs #7, #8, #10, #11, #17, #18, #19, #24, #25, #27, #28, #29 y #30, incluidos el *release* 1.1.0 y el *hotfix* 1.1.1. |

**Nota:** las ramas `feature/sonar-ghas-leonardo` y `fix/*` se subieron desde la cuenta `ayra-serv`. La **revisión y aprobación de cada PR la hizo Leonardo desde su propia cuenta**.

| Pull Request | Contenido | Revisión |
|---|---|---|
| [#7](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/7) | Workflows de SonarCloud y GHAS | Aprobado y fusionado por `leonortizg` |
| [#8](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/8) | Dockerfile y pipeline (Docker, Snyk, Scout) | Aprobado y fusionado por `leonortizg` |
| [#9](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/9) | Borrador de validación en un PR a `main` | Cerrado |
| [#10](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/10) | Correcciones de pruebas, build, seguridad y gate | Aprobado y fusionado por `leonortizg` |
| [#11](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/11) | Quality gate de SonarCloud solo en PRs | Aprobado y fusionado por `leonortizg` |
| [#12](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/12) | Entrega `develop` → `main` | Pipeline en verde |
| [#17](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/17) | El quality gate distingue fallo de build de rechazo por análisis | Aprobado y fusionado por `leonortizg` |
| [#18](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/18) | Demostración controlada del corte del despliegue | Aprobado y fusionado por `leonortizg` |
| [#19](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/19) | Restaura el parche del `Dockerfile` y actualiza este informe | Aprobado y fusionado por `leonortizg` |
| [#24](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/24) | Prueba que falla a propósito, para evidenciar el mensaje del quality gate | Aprobado y fusionado por `leonortizg` |
| [#25](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/25) | Quita la prueba de demostración y devuelve `develop` a verde | Aprobado y fusionado por `leonortizg` |
| [#27](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/27) | Pruebas de aceptación y despliegue continuo al entorno `production` | Aprobado y fusionado por `leonortizg` |
| [#28](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/28) | Rama `release/1.1.0`: versión 1.1.0 y `BRANCHING.md` | Aprobado y fusionado por `leonortizg` |
| [#29](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/29) | Rama `hotfix/1.1.1`: elimina el token del `.npmrc` (hacia `main`) | Aprobado y fusionado por `leonortizg` |
| [#30](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/30) | El mismo hotfix de vuelta a `develop` | Aprobado y fusionado por `leonortizg` |

Evidencias de las revisiones en `docs/evidencias/ev3/leonardo/` (`02` a `07`).

## 6. Problemas encontrados y cómo se resolvieron

El pipeline se iteró hasta quedar en verde. Cada falla fue una detección real de la herramienta correspondiente.

| # | Problema detectado | Herramienta | Causa | Solución |
|---|---|---|---|---|
| 1 | 9 de 10 suites fallaban en el contenedor | Jest en Docker | `@faker-js/faker` v10 es solo ESM y su API cambió | `transformIgnorePatterns` en `jest.config.js`; `number.int()` y manejo de longitud 0 en `test/mother-object/`. **18/18 pruebas** pasan (hoy son 21, ver fila 10). |
| 2 | Falló la construcción de la imagen | `tsc` | Los archivos de demostración `src/quality/*` no compilan a propósito | Se excluyen de `tsconfig.json`. |
| 3 | Acciones sin fijar por SHA (severidad alta) y permisos amplios | SonarCloud `S7637`, `S8233`, `S8264` | Se usaban etiquetas como `@v4` o `@main` | Todas las acciones de terceros fijadas por SHA; permisos mínimos por job. |
| 4 | `trufflehog: flag 'fail' cannot be repeated` | TruffleHog | La acción ya agrega `--fail` | Se quitó el `--fail` duplicado. |
| 5 | Falló la escritura del comentario en el PR | Docker Scout | Faltaba el permiso `pull-requests: write` | Permisos del job ajustados. |
| 6 | **CVE crítico `CVE-2026-4738`** en `zlib` | Docker Scout | Paquete del sistema base Alpine | `RUN apk upgrade --no-cache` en la imagen final → **0 vulnerabilidades**. |
| 7 | `Snyk Code is not enabled (SNYK-CODE-0005)` | Snyk | La función estaba apagada en la organización | Se habilitó *Snyk Code* en *Settings*. |
| 8 | Secreto escrito en `src/index.ts` (High) y XSS en `src/quality/insecure-1-object.ts` (High) | Snyk Code | Credenciales en el código y entrada sin sanear | Credenciales por variable de entorno; entrada filtrada con lista blanca; el endpoint responde JSON y se oculta `X-Powered-By`. |
| 9 | Contraseñas escritas en `src/quality/insecure-2-object.ts` (Medium) | Snyk Code | Credenciales en el código | Se leen de variables de entorno. |
| 10 | *Log injection* (`tssecurity:S5145`) y cobertura nueva < 80 % | SonarCloud | `console.log` de datos de red; `index.ts` sin pruebas | `fetchData` devuelve el dato sin registrarlo; se agregó `test/index.test.ts` (3 pruebas). |
| 11 | HTTP 403 al consultar el quality gate en `develop` | SonarCloud | El plan gratuito solo permite consultar el gate de PRs y de `main` | El paso del gate se ejecuta solo en PRs (`if: github.event_name == 'pull_request'`); el análisis sigue corriendo en todos los eventos. |
| 12 | El `Quality gate` informaba "problemas críticos de seguridad o calidad" cuando lo que fallaba era el build (observación de la docente) | Revisión del pipeline | Trataba los análisis `skipped` como rechazados y no miraba el resultado del build | El job evalúa primero el build y las pruebas y entrega un mensaje distinto para cada causa. Se demostraron **las dos causas** en ejecuciones reales: rechazo por CVE crítico ([Fig. 6b](#fig-6b)) y fallo de pruebas ([Fig. 6e](#fig-6e)). |

## 7. Resultados consolidados

| Requisito de la evaluación | Estado | Evidencia | Ver en GitHub / origen |
|---|---|---|---|
| Fork del repositorio indicado, público | Cumplido | Repositorio de la organización | [Repositorio](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR) |
| Dockerfile para dockerizar la aplicación | Cumplido | [Sección 4.1](#41-parte-1-docker-y-github-actions) | [Dockerfile](Dockerfile) · [.dockerignore](.dockerignore) |
| Construcción de la imagen en Actions | Cumplido | [Fig. 2](#fig-2) | [Job de build](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/45937376352/job/140303600521) · [ci-cd.yml](.github/workflows/ci-cd.yml) |
| Pruebas unitarias dentro del contenedor | Cumplido (21/21 pruebas) | [Fig. 1](#fig-1) | [Log de las pruebas](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/45937376352/job/140303600521) |
| Publicación en Docker Hub si las pruebas pasan | Cumplido | [Fig. 3](#fig-3) | [Docker Hub](https://hub.docker.com/r/ayraserv/auy1102-ev3/tags) · [Job de publicación](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/45937376352/job/140304277070) |
| Disparo en push a `develop` y PR a `main` | Cumplido | [Fig. 2](#fig-2) y [Fig. 7](#fig-7) | [Push a develop](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/45937376352) · [PR a main](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/45937681163) |
| SonarCloud en PRs a `main` | Cumplido, quality gate Passed | [Fig. 4](#fig-4) | [SonarCloud](https://sonarcloud.io/summary/new_code?id=2026-2-AV-AUY1102-Grupo-7_AUY1102-EV3_LO_AR&pullRequest=12) · [sonarcloud.yml](.github/workflows/sonarcloud.yml) |
| Snyk (análisis estático de código y dependencias) | Cumplido | [Fig. 2](#fig-2) | [Job de Snyk](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/45937376352/job/140303881831) |
| GHAS: análisis de dependencias y escaneo de secretos | Cumplido | [Sección 4.2](#github-advanced-security-leonardo) · [Fig. 4b](#fig-4b) | [ghas.yml](.github/workflows/ghas.yml) · [Dependency review](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/45937681163/job/140305154732) · [Secretos](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/45937376352/job/140303881930) · [CodeQL](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/45937376352/job/140303882026) |
| Docker Scout | Cumplido, 0 vulnerabilidades | [Fig. 5](#fig-5) | [Log de Docker Scout](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/45937376352/job/140303881871) |
| Interrupción del despliegue ante problemas críticos | Cumplido y comprobado | [Fig. 6b](#fig-6b) y [6c](#fig-6c) | [Ejecución rechazada](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/47470612075) · [PR #18](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/18) |
| Documentar el propósito y uso de cada rama | Cumplido | [Sección 4.4](#44-ramificación-versionado-semántico-y-despliegue-continuo) | [BRANCHING.md](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/blob/main/BRANCHING.md) |
| Flujo de trabajo con rama `release/*` | Cumplido | [Sección 4.4](#44-ramificación-versionado-semántico-y-despliegue-continuo) · [Fig. 8](#fig-8) | [PR #28](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/28) |
| Flujo de trabajo con rama `hotfix/*` | Cumplido | [Sección 4.4](#44-ramificación-versionado-semántico-y-despliegue-continuo) | [PR #29](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/29) · [PR #30](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/pull/30) |
| Versionado semántico (MAJOR.MINOR.PATCH) | Cumplido | [Fig. 8](#fig-8) | [Releases](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/releases) |
| Pruebas de aceptación antes del despliegue | Cumplido (3/3) | [Sección 4.4](#44-ramificación-versionado-semántico-y-despliegue-continuo) | [pruebas-aceptacion.sh](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/blob/main/scripts/pruebas-aceptacion.sh) · [Job](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/49139421917) |
| Despliegue continuo con aprobación manual | Cumplido | [Fig. 9](#fig-9) y [Fig. 10](#fig-10) | [Ejecución 49139421917](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/49139421917) |
| Artefacto desplegado a producción | Cumplido | [Fig. 11](#fig-11) | [Docker Hub · etiqueta `production`](https://hub.docker.com/r/ayraserv/auy1102-ev3/tags) |
| Políticas de revisión y aprobación en GitHub | Cumplido | [Fig. 12](#fig-12) | [Ramas protegidas](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/branches) · [Entorno production](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/settings/environments) |

| Métrica | Valor |
|---|---|
| Duración del pipeline completo | ≈ 2 min 41 s |
| Pruebas unitarias | 21/21 (11 suites): 18 heredadas y 3 agregadas en `test/index.test.ts` |
| SonarCloud (PR #12) | Gate **Passed** · 0 issues nuevos · cobertura nueva 83,33 % |
| Docker Scout | **0** vulnerabilidades (antes: 1 crítica) |
| Alertas abiertas de code scanning / secret scanning | 0 / 0 |

## 8. Consideraciones éticas, riesgos residuales y recomendaciones

| Tema | Detalle y recomendación |
|---|---|
| **Secretos** | Los tokens se cargaron directamente en *GitHub Actions secrets* y no se escribieron en el código. Algunos tokens quedaron visibles durante la sesión de trabajo: **revocarlos y generar nuevos** antes de cerrar el trabajo (Docker Hub, Snyk, SonarCloud). |
| **`.npmrc` con token** | **Corregido en el hotfix `v1.1.1`**: el archivo se eliminó del repositorio y se agregó a `.gitignore`. El token sigue presente en el **historial** de commits heredado del repositorio plantilla, por lo que debe considerarse comprometido y **revocarse en su origen**. Eliminarlo del historial exigiría reescribirlo, lo que rompería todas las referencias ya publicadas. |
| **Código de demostración** | `src/quality/*` contiene código inseguro intencional de la actividad de la EV2. Se excluyó de la compilación y de la cobertura. Quedan hallazgos *Medium* en `insecure-2-object.ts` que no bloquean el pipeline. |
| **Dependabot** | **38 alertas abiertas** (2 críticas, 25 altas, 8 medias, 3 bajas). **37 corresponden a dependencias de desarrollo**, que no se instalan en la imagen final: esta se construye con `npm ci --omit=dev`. Docker Scout confirma **0 vulnerabilidades en la imagen publicada**. Recomendación: actualizar el *tooling* en un ciclo aparte, con pruebas de regresión. |
| **Quality gate de SonarCloud en `develop`** | Por el límite del plan gratuito solo se verifica en PRs; la protección de `main` depende de ese gate. Un plan de pago permitiría verificar también `develop`. |
| **Revisión de PRs** | En el PR #7 la aprobación se registró **después** del merge; en los demás se aprobó antes de fusionar. **Corregido estructuralmente**: `main` y `develop` tienen protección de ramas con Pull Request y aprobación obligatorios (sección 4.4), de modo que el caso del PR #7 ya no puede repetirse. |
| **Pruebas locales** | El entorno de desarrollo no tenía Node ni motor de Docker en ejecución, por lo que **las validaciones se hicieron en GitHub Actions** (salvo el script del quality gate, probado además con `bash`). |

## 9. Conclusiones

- Se construyó un pipeline que **dockeriza** la aplicación, ejecuta las **pruebas dentro del contenedor** y **publica en Docker Hub** solo si todo pasa, con disparo en push a `develop` y en PR a `main`.
- Se integraron **SonarCloud, Snyk, GitHub Advanced Security y Docker Scout**, y una **compuerta de calidad** que interrumpe el despliegue. Esta se comprobó en una ejecución con build y pruebas correctos en la que un CVE crítico detectado por Docker Scout bloqueó la publicación.
- Las herramientas fueron **complementarias**: Docker Scout encontró un CVE crítico de la imagen, Snyk Code detectó secretos y un XSS, y SonarCloud señaló riesgos en los propios workflows y exigió cobertura. Ninguna de las tres lo habría detectado todo por sí sola.
- Iterar el pipeline y corregir cada hallazgo, en vez de debilitar los umbrales, dejó el resultado final en **0 vulnerabilidades en la imagen**, quality gate **Passed** y **0 alertas** de code scanning y secret scanning.
- El flujo con **ramas, PRs y revisión cruzada** dejó trazabilidad de cada cambio y repartió las responsabilidades entre los dos integrantes.

## 10. Anexos

### 10.1 Commits principales (`develop`)

| Commit | Descripción |
|---|---|
| `7a666cc` | feat(ci): workflows reutilizables de SonarCloud y GHAS |
| `8bc2a51` | fix(sonar): claves reales de organización y proyecto |
| `349a217` | feat(ci): Dockerfile multi-etapa y pipeline CI/CD con Docker, Snyk y Docker Scout |
| `d86446a`, `589b48a`, `d91babc` | fix(test): faker v10 (ESM, `number.int()`, longitud 0) |
| `1a92adc` | fix(build): excluir `src/quality` de la compilación |
| `ee9f304`, `2b08cca` | fix(ci): acciones por SHA, permisos mínimos, TruffleHog, `packages: read` |
| `cf57f4f` | fix(docker): `apk upgrade` para parchear CVE crítico de zlib |
| `2ae018a`, `71b0991`, `9a23341` | fix(security): secretos fuera del código, XSS, log injection, pruebas de `fetchData` |
| `d77d2de` | fix(ci): quality gate de SonarCloud solo en PRs |
| `fbd875c` | fix(ci): el quality gate distingue fallo de build/pruebas de rechazo por análisis |
| `8063b81` | test(demo): quitar temporalmente `apk upgrade` para comprobar el corte |
| `d63a661` | fix(docker): restaurar `apk upgrade` tras la demostración |

### 10.2 Evidencias en el repositorio

```
docs/evidencias/ev3/albert/     capturas del pipeline, pruebas en contenedor, Docker Scout, Docker Hub,
                                checks del PR #12, release v1.1.0 y despliegue a production (15 a 18)
docs/evidencias/ev3/leonardo/   SonarCloud (quality gate) y revisiones/aprobaciones de los PRs #7, #8, #10 y #11
```

### 10.3 Ejecuciones de Actions

| Ejecución | Evento | Resultado |
|---|---|---|
| [45933335910](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/45933335910) | push a `develop` (PR #8) | Falla en build/pruebas; los análisis no se ejecutan y no se publica |
| [47470612075](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/47470612075) | push a `develop` (PR #18, demostración) | Build OK; **quality gate rechaza** por CVE crítico y no se publica |
| [47478485527](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/47478485527) | push a `develop` (PR #24, demostración) | Fallan las pruebas; el gate informa **"Fallo de build o pruebas"** y no se publica |
| [47471127544](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/47471127544) | push a `develop` (PR #19, restauración) | **Éxito** y publicación en Docker Hub |
| [47471455815](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/47471455815) | PR #20 a `main` | **Éxito** (sin publicar) |
| [47473225849](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/47473225849) | PR #22 a `main` | **Éxito** (sin publicar) |
| [45937376352](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/45937376352) | push a `develop` (PR #11) | **Éxito** y publicación en Docker Hub |
| [45937681163](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/45937681163) | PR #12 a `main` | **Éxito** (sin publicar) |
| [49139421917](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/49139421917) | push a `develop` (PR #27) | **Éxito**: pruebas de aceptación 3/3, publicación y **despliegue a `production` tras aprobación manual** |
| [49147158062](https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR/actions/runs/49147158062) | PR #29 a `main` (hotfix) | **Éxito** (sin publicar): confirma que el build funciona sin `.npmrc` |

### 10.4 Cómo reproducir

```bash
git clone https://github.com/2026-2-AV-AUY1102-Grupo-7/AUY1102-EV3_LO_AR.git
cd AUY1102-EV3_LO_AR
docker build --target test -t auy1102-ev3:test .
docker run --rm auy1102-ev3:test            # pruebas unitarias dentro del contenedor
docker build --target runtime -t auy1102-ev3:local .
scripts/pruebas-aceptacion.sh auy1102-ev3:local   # las 3 pruebas de aceptación
```

Secretos requeridos en *Settings → Secrets and variables → Actions*: `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`, `SNYK_TOKEN`, `SONAR_TOKEN`.
