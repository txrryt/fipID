# Tema FipID do Keycloak (login e e-mails) — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Dar às telas de login e aos e-mails do Keycloak a identidade do FipID (logo, cores, tipografia, textos pt-BR), empacotados numa imagem própria do Keycloak que o Dokploy constrói.

**Architecture:**
- **Tema `fipid`** em `infra/keycloak/themes/fipid/`:
  - `login`, que estende `keycloak.v2` (só CSS, recursos e mensagens; nenhum `.ftl` reescrito, a menos que seja indispensável);
  - `email`, que estende `base`, com templates HTML próprios.
- **`infra/keycloak/Dockerfile`** em dois estágios: copia o tema e roda `kc.sh build`. O realm de dev aponta para o tema.
- **Identidade visual** definida uma vez, em `docs/identidade-visual.md` (no repositório `fipid-front`). O portal Next.js vai reutilizar o mesmo documento.

**Tech Stack:** Keycloak 26.8.1 (temas FreeMarker, PatternFly 5 do `keycloak.v2`), CSS puro, Docker, Mailpit, Playwright (só para screenshots de verificação, via `npx`).

**Spec:** `C:\Users\diniz\Documents\programacao\fipid\fipid-front\docs\superpowers\specs\2026-12-02-fipid-fase2-design.md` (Parte 2 e "Identidade visual").

## Global Constraints

- **Repositório:** `C:\Users\diniz\Documents\programacao\fipid\fipID`, branch `feat/realm-seguranca` (local, não publicar). O realm de dev é `infra/keycloak/fipid-dev-realm.json`.
- **Skill obrigatória (pedido do dono):** usar a skill `frontend-design` em todo trabalho visual. A direção estética é "institucional moderno", nada de template genérico.
- **Cores:**
  - azul `#0033C4` (escuro `#0028B5`), laranja `#F26B0F`;
  - o laranja nunca vai em texto pequeno sobre branco (contraste); botões primários são azuis;
  - contraste WCAG AA em todo texto.
- **Logo:** `C:\Users\diniz\Documents\programacao\fipid\fipid-front\logo.png` (1600×533, fundo transparente). Copie para o tema; gere uma versão otimizada (≤ 60 KB) e o símbolo isolado (o "E" com a pessoa, lado esquerdo) para favicon.
- **Fontes:**
  - arquivos `.woff2` locais, com a licença OFL junto;
  - nenhuma chamada a Google Fonts ou CDN em runtime;
  - as mesmas fontes serão usadas no portal.
- **Textos** em pt-BR, claros, sem jargão. `pt-BR` é o idioma padrão do realm.
- **Nenhum segredo** no repositório.
- **Containers:**
  - **nunca** tocar nos containers `fipid-keycloak` e `fipid-keycloak-db` (são do dono);
  - para testar, use um projeto compose descartável: `KC_DB_PASSWORD=teste123 KC_ADMIN_USER=admin KC_ADMIN_PASSWORD=teste123 docker compose -p fipid-kc-teste up -d --build`;
  - deixe-o `down -v` (com o mesmo `-p`) ao terminar.
- Mensagens de commit em pt-BR terminando com uma linha em branco e `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

- **Celular estreito (360 px):** a tela de login cabe sem rolagem horizontal; logo e botão visíveis sem zoom.
- **Erro de senha / conta bloqueada pela proteção contra força bruta:** a mensagem aparece em pt-BR, legível, com o mesmo visual (não cai no estilo padrão).
- **Primeiro acesso (atualizar senha):** a tela de definir senha mostra os requisitos da política (12 a 128 caracteres, não igual ao usuário ou e-mail, sem repetir as 3 últimas) de forma compreensível.
- **E-mail aberto no Gmail:** o HTML não depende de CSS externo nem de fontes web; o botão do link funciona, e o texto alternativo existe para clientes sem HTML.
- **Atualização do Keycloak:** o tema não sobrescreve `.ftl` sem necessidade, então uma versão nova do Keycloak não quebra as telas.

---

### Task 1: Identidade visual, tema de login e imagem do Keycloak

**Files:**
- Create: `C:\Users\diniz\Documents\programacao\fipid\fipid-front\docs\identidade-visual.md`
  - tokens: cores com usos, escala tipográfica, fontes escolhidas e por quê, raios, sombras, espaçamentos, regras de uso da logo e do laranja;
  - commit no repositório `fipid-front`.
- Create: `infra/keycloak/themes/fipid/login/theme.properties` (`parent=keycloak.v2`, `import=common/keycloak`, `styles` = estilos do pai + `css/fipid.css`, `locales=pt-BR,en`)
- Create: `infra/keycloak/themes/fipid/login/resources/css/fipid.css`, `resources/img/` (logo, símbolo, favicon), `resources/fonts/` (woff2 + OFL)
- Create: `infra/keycloak/themes/fipid/login/messages/messages_pt_BR.properties` (só as chaves que vale ajustar: título, boas-vindas, mensagens de erro de login e de bloqueio, requisitos de senha)
- Create: `infra/keycloak/Dockerfile`
  - `FROM quay.io/keycloak/keycloak:26.8.1 AS builder`;
  - `ENV KC_DB=postgres KC_HEALTH_ENABLED=true`;
  - `COPY themes/ /opt/keycloak/themes/`;
  - `RUN /opt/keycloak/bin/kc.sh build`;
  - estágio final `FROM quay.io/keycloak/keycloak:26.8.1`, copiando `/opt/keycloak/` do builder;
  - `ENTRYPOINT ["/opt/keycloak/bin/kc.sh"]` e `CMD ["start","--optimized"]`.
- Modify: `docker-compose.yml`: o serviço `keycloak` passa a `build: ./infra/keycloak` (dev continua `start-dev --import-realm`, montando os temas por volume para editar sem rebuild).
- Modify: `infra/keycloak/fipid-dev-realm.json`: `loginTheme: "fipid"`, `emailTheme: "fipid"`, `internationalizationEnabled: true`, `supportedLocales: ["pt-BR","en"]`, `defaultLocale: "pt-BR"`.
- Modify: `README.md`: seção do tema (como editar, como o Dokploy constrói a imagem: Build Type Dockerfile, contexto `infra/keycloak`, comando `start --optimized`, sem `--import-realm` em produção).

**Interfaces:**
- **Produces** `identidade-visual.md`, que o plano do portal consome. Ele precisa trazer valores exatos (hex, nomes de fonte, pesos, tamanhos em rem, raios) e os nomes dos arquivos de fonte.

- [ ] **Step 1: Invoke the `frontend-design` skill** e defina a direção visual. Escreva `identidade-visual.md` com os tokens.
- [ ] **Step 2: Write the failing check.** Script `infra/keycloak/verificar-tema.sh` (ou `.mjs`) que:
  - sobe o stack descartável;
  - abre `http://localhost:8080/realms/fipid-dev/account` (redireciona ao login);
  - confere que o HTML do login referencia `fipid.css` e que `<html lang="pt-BR">`;
  - tira screenshots em 1280 px e 360 px para a pasta de scratch;
  - falha se `fipid.css` não estiver na página.
- [ ] **Step 3: Run to verify it fails**
  - Run: `bash infra/keycloak/verificar-tema.sh`
  - Expected: FAIL (o tema ainda não existe).
- [ ] **Step 4: Implement** o tema de login, a imagem e as mudanças no realm e no compose. Cubra também, só com CSS e mensagens: esqueci a senha, atualizar senha, verificar e-mail, OTP (configurar e informar código), página de erro, conta bloqueada.
- [ ] **Step 5: Run and inspect**
  - Run: `bash infra/keycloak/verificar-tema.sh`
  - Expected: PASS.
  - Olhe os screenshots (1280 e 360 px) de login, esqueci a senha, atualizar senha e erro de login. Anexe os caminhos no relatório.
  - Confira o contraste dos textos sobre o fundo escolhido.
- [ ] **Step 6: Build the production image**
  - Run: `docker build -t fipid-keycloak:teste infra/keycloak`
  - Expected: sucesso.
  - Depois, `docker run --rm fipid-keycloak:teste show-config | grep -i theme`, ou confira que a imagem sobe com `start --optimized` e `KC_HOSTNAME` de teste.
- [ ] **Step 7: Commit** (nos dois repositórios)
  - `feat: tema FipID na tela de login e imagem própria do Keycloak`
  - no `fipid-front`: `docs: identidade visual do FipID`

### Task 2: Tema de e-mail

**Files:**
- Create: `infra/keycloak/themes/fipid/email/theme.properties` (`parent=base`, `locales=pt-BR,en`)
- Create: `infra/keycloak/themes/fipid/email/html/template.ftl` (layout com a logo e cores inline, largura máxima de 600 px, tabelas, sem fontes web), `html/executeActions.ftl`, `html/email-verification.ftl`, `html/password-reset.ftl`, e os equivalentes em `text/`
- Create: `infra/keycloak/themes/fipid/email/messages/messages_pt_BR.properties` (assuntos e textos: "Crie sua senha do FipID", validade do link em linguagem humana, aviso "se não foi você, ignore")
- **Logo no e-mail:** use URL absoluta servida pelo próprio Keycloak (`${url.resourcesUrl}` não existe no tema de e-mail; use a URL do tema de login, `/resources/<versão>/login/fipid/img/...`, montada a partir de `${link}` ou de propriedade configurável). **Não** use imagem em base64 (o Gmail bloqueia).

**Interfaces:**
- **Consumes:** `identidade-visual.md` da Task 1.

- [ ] **Step 1: Invoke the `frontend-design` skill** (adaptada às limitações de e-mail).
- [ ] **Step 2: Write the failing check.** Estenda o script de verificação:
  - pelo admin API (admin de bootstrap), cria um usuário de teste e chama `execute-actions-email` com `UPDATE_PASSWORD` e `VERIFY_EMAIL`;
  - lê o e-mail no Mailpit (`http://localhost:8025/api/v1/message/<id>`);
  - confere: assunto em pt-BR, HTML contendo a logo, o botão com o link e a versão texto presente;
  - salva o HTML em scratch e tira screenshot.
- [ ] **Step 3: Run to verify it fails**
  - Expected: FAIL (assunto ainda é o padrão).
- [ ] **Step 4: Implement** os templates e as mensagens.
- [ ] **Step 5: Run and inspect**
  - Expected: PASS.
  - Olhe o screenshot do e-mail; confira que o link de ação funciona (abrir o link leva à tela de definir senha com o tema).
- [ ] **Step 6: Commit**
  - `feat: e-mails do Keycloak com a identidade do FipID`
