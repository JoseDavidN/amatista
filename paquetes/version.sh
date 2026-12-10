# Versión de los paquetes de Amatista: AAAA.MM.DD.N del último commit que
# tocó los archivos del paquete (N: el número de ese commit dentro de su día,
# desde 1). Así cada commit de main que cambia un paquete le da una versión
# nueva, y los demás paquetes no cambian. Lo usan los PKGBUILD:
#   pkgver=$(amatista_version "$_raiz" carpetas del paquete...)
amatista_version() {
  local raiz=$1 commit dia
  shift
  commit=$(git -C "$raiz" log -1 --format=%H -- "$@" 2>/dev/null)
  [[ -n $commit ]] || commit=HEAD
  dia=$(TZ=UTC git -C "$raiz" log -1 --format=%cd --date=format-local:%Y.%m.%d "$commit")
  printf '%s.%s\n' "$dia" \
    "$(TZ=UTC git -C "$raiz" log --format=%cd --date=format-local:%Y.%m.%d "$commit" | grep -c "^$dia\$")"
}
