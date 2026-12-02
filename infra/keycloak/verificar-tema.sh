#!/usr/bin/env bash
# Sobe um stack descartável, confere que a tela de login usa o tema fipid e tira screenshots.
# Uso: bash infra/keycloak/verificar-tema.sh [pasta-dos-screenshots]
# MANTER=1 deixa o stack de pé ao terminar (para inspecionar); senão ele é apagado (down -v).
set -euo pipefail

cd "$(dirname "$0")/../.."
SAIDA="${1:-${TMPDIR:-/tmp}/fipid-tema}"
mkdir -p "$SAIDA"
PROJETO=fipid-kc-teste
BASE=http://localhost:8080

# Senhas só deste stack de teste, que é apagado ao final.
export KC_DB_PASSWORD=teste123 KC_ADMIN_USER=admin KC_ADMIN_PASSWORD=teste123
compose() { docker compose -p "$PROJETO" "$@"; }
[ "${MANTER:-0}" = 1 ] || trap 'compose down -v >/dev/null 2>&1' EXIT

compose up -d --build

echo "Aguardando o Keycloak..."
for _ in $(seq 1 90); do
  curl -sf "$BASE/realms/fipid-dev/.well-known/openid-configuration" >/dev/null && break
  sleep 2
done

# Tela de login do console de conta (PKCE S256 obrigatório; o challenge só precisa ter o formato certo).
LOGIN="$BASE/realms/fipid-dev/protocol/openid-connect/auth?client_id=account-console&response_type=code&scope=openid"
LOGIN="$LOGIN&redirect_uri=$BASE/realms/fipid-dev/account/&code_challenge=E9Melhoe2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM&code_challenge_method=S256"
HTML=$(curl -sfL "$LOGIN")

falhou=0
grep -q 'css/fipid.css' <<<"$HTML" && echo "ok: fipid.css na página" || { echo "FALHA: fipid.css não está na página de login"; falhou=1; }
grep -q '<html[^>]*lang="pt-BR"' <<<"$HTML" && echo 'ok: <html lang="pt-BR">' || { echo 'FALHA: <html lang="pt-BR"> ausente'; falhou=1; }
grep -qi 'fonts.googleapis\|fonts.gstatic' <<<"$HTML" && { echo "FALHA: fonte carregada de CDN"; falhou=1; } || echo "ok: sem fontes de CDN"

for largura in 1280 360; do
  npx --yes playwright@1.65.2 screenshot --full-page --viewport-size="$largura,800" "$LOGIN" "$SAIDA/login-$largura.png" >/dev/null \
    && echo "screenshot: $SAIDA/login-$largura.png"
done

exit $falhou
