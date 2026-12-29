#!/usr/bin/env bash
# ==========================================================
# Repo pacman [amatista] en el release "repo" de GitHub
#
# Compila los paquetes cuya versión aún no está publicada (los de paquetes/
# y los del AUR de paquetes/listas/recompilar-aur.txt), los firma, actualiza la base de datos
# (repo-add) y sube todo al release. Las versiones viejas se borran.
# En pacman.conf:
#   [amatista]
#   Server = https://github.com/JoseDavidN/amatista/releases/download/repo
#
# Lo ejecuta .github/workflows/repo.yml como un usuario normal (makepkg no
# corre como root) con la clave privada ya importada en gpg y:
#   GH_TOKEN        token con permiso para escribir releases
#   GPG_PASSPHRASE  contraseña de la clave
#   CLAVE           huella de la clave
# ==========================================================
set -euo pipefail

RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
REPO_GH="${GITHUB_REPOSITORY:-JoseDavidN/amatista}"
ETIQUETA=repo
BASE=amatista
TRABAJO="${TRABAJO:-$(mktemp -d)}"
SALIDA="$TRABAJO/salida"
mkdir -p "$SALIDA" "$TRABAJO/aur" "$TRABAJO/build" "$TRABAJO/fuentes"
export BUILDDIR="$TRABAJO/build" SRCDEST="$TRABAJO/fuentes" PKGDEST="$SALIDA"
export PACKAGER="Amatista <https://github.com/$REPO_GH>"

aviso() { echo "::notice::$*"; }

firmar() {
  gpg --batch --yes --pinentry-mode loopback --passphrase-fd 0 \
    --local-user "$CLAVE" --detach-sign --no-armor "$1" <<<"$GPG_PASSPHRASE"
}

# ---------- Estado publicado ----------
if ! gh release view "$ETIQUETA" -R "$REPO_GH" >/dev/null 2>&1; then
  gh release create "$ETIQUETA" -R "$REPO_GH" --latest=false \
    --title "Repositorio de paquetes" \
    --notes "Repo pacman [amatista]. Server = https://github.com/$REPO_GH/releases/download/$ETIQUETA"
fi
mapfile -t PUBLICADOS < <(gh release view "$ETIQUETA" -R "$REPO_GH" --json assets -q '.assets[].name')
publicado() { printf '%s\n' "${PUBLICADOS[@]}" | grep -qxF "$1"; }

# La base de datos actual (en el release van como amatista.db y amatista.files)
for b in db files; do
  if publicado "$BASE.$b"; then
    gh release download "$ETIQUETA" -R "$REPO_GH" -p "$BASE.$b" -O "$SALIDA/$BASE.$b.tar.gz" --clobber
  fi
done

# ---------- Compilar lo que falta ----------
NUEVOS=()
NOMBRES=()

# Nombre del archivo que dará el PKGBUILD de la carpeta actual. GitHub no
# admite ":" en los nombres: con época (1:4.10...) va un "." en su lugar
archivo_esperado() {
  local info nombre version rel epoca arq
  info=$(makepkg --printsrcinfo)
  nombre=$(sed -n 's/^pkgname = //p' <<<"$info" | head -n 1)
  version=$(sed -n 's/^\tpkgver = //p' <<<"$info")
  rel=$(sed -n 's/^\tpkgrel = //p' <<<"$info")
  epoca=$(sed -n 's/^\tepoch = //p' <<<"$info")
  arq=$(sed -n 's/^\tarch = //p' <<<"$info" | head -n 1)
  [[ $arq == any ]] || arq=x86_64
  printf '%s %s-%s%s-%s-%s.pkg.tar.zst\n' "$nombre" "$nombre" "${epoca:+$epoca.}" "$version" "$rel" "$arq"
}

# construir <carpeta> <opciones de makepkg>
construir() {
  local carpeta=$1 nombre archivo hecho
  shift
  cd "$carpeta"
  read -r nombre archivo < <(archivo_esperado)
  if publicado "$archivo"; then
    echo "al día: $archivo"
    return 0
  fi
  echo "::group::$archivo"
  makepkg -f -c --noconfirm "$@"
  echo "::endgroup::"
  hecho=$(find "$SALIDA" -maxdepth 1 -name "$nombre-[0-9]*.pkg.tar.zst" -newer "$TRABAJO/inicio" | head -n 1)
  [[ -n $hecho ]] || { echo "no se encontró el paquete de $nombre" >&2; return 1; }
  if [[ ${hecho##*/} != "$archivo" ]]; then
    mv "$hecho" "$SALIDA/$archivo"
  fi
  firmar "$SALIDA/$archivo"
  NUEVOS+=("$SALIDA/$archivo")
  NOMBRES+=("$nombre")
}

touch "$TRABAJO/inicio"

# Paquetes propios: sin comprobar dependencias (dependen unos de otros y del
# AUR). Mitis y Tirion se compilan: instalan sus dependencias (Qt de Arch)
for d in "$RAIZ"/paquetes/*/; do
  [[ -f $d/PKGBUILD ]] || continue
  if [[ ${d%/} == */mitis || ${d%/} == */tirion ]]; then
    construir "$d" -s
  else
    construir "$d" -d
  fi
done

# Del AUR, con sus dependencias de compilación
while read -r p; do
  [[ -z $p || $p == \#* ]] && continue
  rm -rf "$TRABAJO/aur/$p"
  git clone -q --depth 1 "https://aur.archlinux.org/$p.git" "$TRABAJO/aur/$p"
  construir "$TRABAJO/aur/$p" -s
done < "$RAIZ/paquetes/listas/recompilar-aur.txt"

# Paquetes que ya no existen (sustituidos por otro con replaces=)
RETIRADOS=(mitis-bin)
QUITAR=()
if [[ -f $SALIDA/$BASE.db.tar.gz ]]; then
  for nombre in "${RETIRADOS[@]}"; do
    if tar -tzf "$SALIDA/$BASE.db.tar.gz" | grep -qE "^${nombre//+/\\+}-[^-]+-[^-]+/desc$"; then
      QUITAR+=("$nombre")
    fi
  done
fi

if ((${#NUEVOS[@]} == 0 && ${#QUITAR[@]} == 0)); then
  echo "El repo ya está al día."
  exit 0
fi

# ---------- Base de datos ----------
cd "$SALIDA"
((${#NUEVOS[@]} == 0)) || repo-add -q "$BASE.db.tar.gz" "${NUEVOS[@]}"
((${#QUITAR[@]} == 0)) || repo-remove -q "$BASE.db.tar.gz" "${QUITAR[@]}"
for b in db files; do
  cp --remove-destination "$BASE.$b.tar.gz" "$BASE.$b"
  firmar "$BASE.$b"
done

# ---------- Subir ----------
subir=()
for f in "${NUEVOS[@]}"; do subir+=("$f" "$f.sig"); done
((${#subir[@]} == 0)) || gh release upload "$ETIQUETA" -R "$REPO_GH" --clobber "${subir[@]}"
gh release upload "$ETIQUETA" -R "$REPO_GH" --clobber \
  "$BASE.db" "$BASE.db.sig" "$BASE.files" "$BASE.files.sig"

# Versiones viejas de los paquetes que cambiaron
for i in "${!NOMBRES[@]}"; do
  nombre=${NOMBRES[$i]}
  nuevo=${NUEVOS[$i]##*/}
  for viejo in "${PUBLICADOS[@]}"; do
    [[ $viejo == "$nuevo" || $viejo == "$nuevo.sig" ]] && continue
    if [[ $viejo =~ ^${nombre//+/\\+}-[0-9][^-]*-[0-9.]+-(any|x86_64)\.pkg\.tar\.zst(\.sig)?$ ]]; then
      gh release delete-asset "$ETIQUETA" "$viejo" -R "$REPO_GH" --yes
    fi
  done
done

# Archivos de los retirados
for nombre in "${QUITAR[@]}"; do
  for viejo in "${PUBLICADOS[@]}"; do
    if [[ $viejo =~ ^${nombre//+/\\+}-[0-9][^-]*-[0-9.]+-(any|x86_64)\.pkg\.tar\.zst(\.sig)?$ ]]; then
      gh release delete-asset "$ETIQUETA" "$viejo" -R "$REPO_GH" --yes
    fi
  done
done

((${#NUEVOS[@]} == 0)) || printf 'Publicado: %s\n' "${NUEVOS[@]##*/}"
((${#QUITAR[@]} == 0)) || printf 'Retirado: %s\n' "${QUITAR[@]}"
