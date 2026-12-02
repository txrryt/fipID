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
# Os CSS (e as fontes que eles pedem em url()/@import) também não podem apontar para fora.
CSS_EXTERNO=
while read -r href; do
  CSS_EXTERNO+=$(curl -sfL "$BASE$href" | grep -Eio "(url\([\"' ]*|@import[ \"']+)https?://[^)\"' ]+" || true)
done < <(grep -Eo 'href="[^"]*\.css"' <<<"$HTML" | sed 's/^href="//; s/"$//; s/&amp;/\&/g')
[ -z "$CSS_EXTERNO" ] && echo "ok: CSS sem url() nem @import externos" || { echo "FALHA: CSS pede recurso externo: $CSS_EXTERNO"; falhou=1; }

for largura in 1280 1100 1024 900 768 360; do
  npx --yes playwright@1.65.2 screenshot --wait-for-timeout=1500 --full-page --viewport-size="$largura,800" "$LOGIN" "$SAIDA/login-$largura.png" >/dev/null \
    && echo "screenshot: $SAIDA/login-$largura.png"
done

# --- E-mail "Crie sua senha": admin API dispara execute-actions-email; lê no Mailpit. ---
ADM="$BASE/admin/realms/fipid-dev"
TOKEN=$(curl -sf -d client_id=admin-cli -d grant_type=password -d username="$KC_ADMIN_USER" -d password="$KC_ADMIN_PASSWORD"   "$BASE/realms/master/protocol/openid-connect/token" | node -pe 'JSON.parse(require("fs").readFileSync(0)).access_token')
AUTH="Authorization: Bearer $TOKEN"
curl -sf -X POST -H "$AUTH" -H 'Content-Type: application/json' "$ADM/users"   -d '{"username":"maria.teste@fipid.local","email":"maria.teste@fipid.local","firstName":"Maria","lastName":"Teste","enabled":true}'
UID_=$(curl -sf -H "$AUTH" "$ADM/users?username=maria.teste@fipid.local&exact=true" | node -pe 'JSON.parse(require("fs").readFileSync(0))[0].id')
curl -sf -X PUT -H "$AUTH" -H 'Content-Type: application/json'   "$ADM/users/$UID_/execute-actions-email?client_id=account-console&redirect_uri=$BASE/realms/fipid-dev/account/"   -d '["UPDATE_PASSWORD","VERIFY_EMAIL"]'
sleep 3
MID=$(curl -sf http://localhost:8025/api/v1/messages | node -pe 'JSON.parse(require("fs").readFileSync(0)).messages[0].ID')
MSG=$(curl -sf "http://localhost:8025/api/v1/message/$MID")
field() { node -pe "const m=JSON.parse(require('fs').readFileSync(0)); $1" <<<"$MSG"; }
ASSUNTO=$(field 'm.Subject'); EHTML=$(field 'm.HTML'); ETEXTO=$(field 'm.Text')
printf '%s' "$EHTML" > "$SAIDA/email-crie-sua-senha.html"
printf '%s' "$ETEXTO" > "$SAIDA/email-crie-sua-senha.txt"
[ "$ASSUNTO" = "Crie sua senha do FipID" ] && echo "ok: assunto pt-BR" || { echo "FALHA: assunto era '$ASSUNTO'"; falhou=1; }
grep -q '/login/fipid/img/logo.png' <<<"$EHTML" && echo "ok: logo no e-mail" || { echo "FALHA: logo ausente no HTML do e-mail"; falhou=1; }
LINK=$(grep -o 'https\?://[^" <]*action-token[^" <]*' <<<"$EHTML" | head -1 | sed 's/&amp;/\&/g')
[ -n "$LINK" ] && grep -q "$(sed 's/[?&=]/./g' <<<"${LINK:0:60}")" <<<"$ETEXTO" && echo "ok: botão com link e versão texto" || { echo "FALHA: link ausente no HTML ou no texto"; falhou=1; }
grep -qi 'src="data:\|<link \|@import\|fonts.g' <<<"$EHTML" && { echo "FALHA: e-mail com base64, CSS externo ou fonte web"; falhou=1; } || echo "ok: e-mail sem base64, CSS externo ou fonte web"
[ "$(curl -sL -o /dev/null -w '%{http_code}' "$(grep -o 'https\?://[^" ]*logo.png' <<<"$EHTML" | head -1)")" = 200 ] && echo "ok: URL da logo responde 200" || { echo "FALHA: URL da logo não responde"; falhou=1; }
if [ -n "$LINK" ]; then
  npx --yes playwright@1.65.2 screenshot --full-page --viewport-size="1280,800" "$LINK" "$SAIDA/email-link-acao.png" >/dev/null && echo "screenshot: $SAIDA/email-link-acao.png"
fi
npx --yes playwright@1.65.2 screenshot --full-page --viewport-size="700,800" "file:///$(cd "$SAIDA" && pwd -W 2>/dev/null || pwd)/email-crie-sua-senha.html" "$SAIDA/email-600.png" >/dev/null && echo "screenshot: $SAIDA/email-600.png"
npx --yes playwright@1.65.2 screenshot --full-page --viewport-size="360,800" "file:///$(cd "$SAIDA" && pwd -W 2>/dev/null || pwd)/email-crie-sua-senha.html" "$SAIDA/email-360.png" >/dev/null && echo "screenshot: $SAIDA/email-360.png"

exit $falhou
