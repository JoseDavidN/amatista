#!/usr/bin/env bash
# ==========================================================
# Repo pacman [amatista]: clave y pacman.conf
# (lo usan install.sh y paquetes/migrar-a-paquetes.sh; piden sudo)
# ==========================================================

REPO_SERVIDOR="https://github.com/JoseDavidN/amatista/releases/download/repo"
REPO_HUELLA=8E4180E2AB676D3FB92F87E814C5DA047241BFD5
REPO_CLAVE_URL="https://raw.githubusercontent.com/JoseDavidN/amatista/main/paquetes/amatista-keyring/amatista.asc"

# Paquetes que pide el metapaquete "amatista"
REPO_PAQUETES=(amatista amatista-keyring amatista-escritorio amatista-sistema amatista-greeter
               amatista-arranque amatista-cursor amatista-iconos mitis tirion)

# El repo publicado tiene todo lo que pide el metapaquete (antes de tocar nada)
repo_completo() {
  local db p
  db="$(mktemp)"
  if ! curl -fsSL --retry 3 "$REPO_SERVIDOR/amatista.db" -o "$db"; then
    echo "No se pudo descargar la lista de paquetes de [amatista]." >&2
    rm -f "$db"; return 1
  fi
  for p in "${REPO_PAQUETES[@]}"; do
    if ! tar -tzf "$db" | grep -qE "^$p-[0-9][^/]*/$"; then
      echo "Falta $p en el repo [amatista]." >&2
      rm -f "$db"; return 1
    fi
  done
  rm -f "$db"
}

# Clave en el llavero de pacman. Solo se acepta la clave con la huella esperada;
# después la mantiene el paquete amatista-keyring
repo_clave() {
  local tmp
  if sudo pacman-key --list-keys "$REPO_HUELLA" >/dev/null 2>&1; then
    echo "clave: ya está en pacman"
    return 0
  fi
  tmp="$(mktemp)"
  curl -fsSL --retry 3 "$REPO_CLAVE_URL" -o "$tmp" || { rm -f "$tmp"; return 1; }
  if ! gpg --show-keys --with-colons "$tmp" 2>/dev/null | grep -q "^fpr:::::::::$REPO_HUELLA:"; then
    echo "La clave descargada no es la de Amatista." >&2
    rm -f "$tmp"; return 1
  fi
  sudo pacman-key --add "$tmp" && sudo pacman-key --lsign-key "$REPO_HUELLA"
  local r=$?
  rm -f "$tmp"
  return $r
}

# [amatista] al final de /etc/pacman.conf (respaldo: /etc/pacman.conf.antes-de-amatista)
repo_pacman_conf() {
  if grep -q '^\[amatista\]' /etc/pacman.conf; then
    echo "pacman.conf: [amatista] ya está"
    return 0
  fi
  sudo cp -n /etc/pacman.conf /etc/pacman.conf.antes-de-amatista
  printf '\n# Amatista (paquetes firmados, https://github.com/JoseDavidN/amatista)\n[amatista]\nSigLevel = Required DatabaseRequired\nServer = %s\n' "$REPO_SERVIDOR" \
    | sudo tee -a /etc/pacman.conf >/dev/null
  echo "pacman.conf: [amatista] agregado"
}
