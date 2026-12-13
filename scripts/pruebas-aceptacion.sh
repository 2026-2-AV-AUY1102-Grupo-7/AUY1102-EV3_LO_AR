#!/usr/bin/env bash
#
# Pruebas de aceptacion sobre la imagen de produccion ya construida.
# Se ejecutan ANTES de desplegar: si alguna falla, el despliegue no ocurre.
#
# Uso: scripts/pruebas-aceptacion.sh <imagen>
set -uo pipefail

IMAGEN="${1:?Uso: scripts/pruebas-aceptacion.sh <imagen>}"
fallos=0

ejecutar() {
  local nombre="$1"; shift
  echo "::group::$nombre"
  if "$@"; then
    echo "[OK] $nombre"
  else
    echo "::error title=Prueba de aceptacion fallida::$nombre"
    fallos=$((fallos + 1))
  fi
  echo "::endgroup::"
}

# AC1: la imagen arranca y el proceso termina sin error.
ac1_arranque() {
  docker run --rm "$IMAGEN"
}

# AC2: la libreria publicada expone su API publica completa.
ac2_api_publica() {
  docker run --rm "$IMAGEN" node -e '
    const lib = require("./dist/index.js");
    const esperado = ["fetchData", "StringValueObject", "NumberValueObject", "EnumValueObject", "DateValueObject"];
    const faltan = esperado.filter((n) => lib[n] === undefined);
    if (faltan.length) {
      console.error("Faltan exportaciones: " + faltan.join(", "));
      process.exit(1);
    }
    console.log("Exportaciones presentes: " + esperado.join(", "));
  '
}

# AC3: el contenedor no corre como root (requisito de seguridad del despliegue).
ac3_usuario_no_root() {
  local usuario
  usuario=$(docker run --rm "$IMAGEN" whoami)
  echo "Usuario del contenedor: $usuario"
  [ "$usuario" = "node" ]
}

echo "Pruebas de aceptacion sobre $IMAGEN"
ejecutar "AC1 - la imagen arranca sin errores" ac1_arranque
ejecutar "AC2 - la libreria expone su API publica" ac2_api_publica
ejecutar "AC3 - el contenedor no corre como root" ac3_usuario_no_root

echo
if [ "$fallos" -gt 0 ]; then
  echo "::error::$fallos prueba(s) de aceptacion fallaron: se interrumpe el despliegue a produccion."
  exit 1
fi
echo "Las 3 pruebas de aceptacion pasaron: la imagen puede desplegarse."
