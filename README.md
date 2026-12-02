# fipID

Sistema de identidade e autenticação com **login único (SSO)**, desenvolvido em equipe.

Com uma única conta no fipID, o usuário acessa diferentes sistemas integrados sem precisar de um login e uma senha para cada aplicação, no mesmo conceito do "Entrar com Google".

O fipID utiliza o **Keycloak** como plataforma de gerenciamento de identidade, responsável por autenticação, sessões, permissões e integração com as aplicações, por meio dos padrões OAuth 2.0 e OpenID Connect (OIDC).

## Objetivos

- Centralizar o gerenciamento de usuários
- Permitir login único em diferentes sistemas
- Reduzir a quantidade de senhas que o usuário precisa memorizar
- Aumentar a segurança da autenticação (MFA, bloqueio por tentativas, auditoria)
- Controlar sessões, permissões e acessos por aplicação
- Facilitar a integração de novos sistemas

## Como funciona

1. O usuário acessa uma aplicação integrada.
2. A aplicação identifica que ele não está autenticado e o redireciona para o fipID.
3. O usuário informa suas credenciais e o fipID cria uma sessão.
4. O fipID devolve à aplicação as informações para identificar o usuário, e a aplicação concede o acesso conforme as permissões dele.
5. Ao acessar outra aplicação integrada, o usuário reaproveita a sessão do fipID e entra sem novo login.

```text
                    ┌──────────────────┐
                    │      USUÁRIO     │
                    └────────┬─────────┘
                             │
                             ▼
                    ┌──────────────────┐
                    │      fipID       │
                    │     Keycloak     │
                    └────────┬─────────┘
                             │
              ┌──────────────┼──────────────┐
              │              │              │
              ▼              ▼              ▼
       ┌────────────┐ ┌────────────┐ ┌────────────┐
       │   Portal   │ │  Sistema   │ │ Biblioteca │
       │  do Aluno  │ │ Acadêmico  │ │  Digital   │
       └────────────┘ └────────────┘ └────────────┘
```

## Tecnologias

- Keycloak 26.8.1 (identidade e autenticação)
- OpenID Connect e OAuth 2.0
- PostgreSQL 16 (banco de dados do Keycloak)
- Docker e Docker Compose

## Status da configuração

- [x] Iniciar o Keycloak via Docker
- [x] Criar o Realm `fipid-dev`
- [x] Criar o Client `fipid-app`
- [x] Criar usuário de teste
- [ ] Testar o fluxo de autenticação
- [ ] Padronizar a configuração para a equipe

## Roadmap

- [ ] Exportar o realm para `infra/keycloak/` e importá-lo automaticamente ao subir o ambiente
- [ ] Configurar o realm conforme os requisitos (campos do cadastro, política de senha, MFA, eventos, roles e grupos)
- [x] Tema em português e responsivo
- [ ] Aplicações de exemplo integradas, para validar o SSO e a autorização por aplicação
- [ ] Guia de integração para novos sistemas
- [ ] Dashboard administrativo
- [ ] Preparação para produção (proxy reverso com HTTPS, backups e monitoramento)
- [ ] Testes de aceitação

## Como rodar o ambiente local

### Pré-requisitos

- [Git](https://git-scm.com)
- [Docker Desktop](https://www.docker.com/products/docker-desktop/) (Windows/macOS) ou Docker Engine com Compose (Linux)
- Windows: WSL2 habilitado (`wsl --install` no PowerShell como administrador)

Confira se o Docker está funcionando:

```bash
docker --version
docker compose version
```

### Passo a passo

1. Clone o repositório (de preferência fora de pastas sincronizadas, como o OneDrive):

```bash
   git clone https://github.com/txrryt/fipID.git
   cd fipID
```

2. Crie seu arquivo de variáveis a partir do modelo:

```bash
   # Windows (PowerShell)
   copy .env.example .env
   # Linux/macOS
   cp .env.example .env
```

3. Abra o `.env` e troque os valores `troque-isto` por senhas locais de desenvolvimento.
   Use apenas letras e números e **nunca** reutilize senhas reais.

4. Suba o ambiente:

```bash
   docker compose up -d
```

5. Aguarde cerca de 1 minuto (o Keycloak demora para iniciar). Para acompanhar:

```bash
   docker compose logs -f keycloak
```

6. Acesse:
   - Console de administração: http://localhost:8080/admin (realm `master`, usuário e senha definidos no `.env`)
   - Conta de usuário do realm de desenvolvimento: http://localhost:8080/realms/fipid-dev/account

### O que o realm `fipid-dev` já traz

- **Bloqueio de tentativas:** 5 senhas erradas bloqueiam o login por 1 minuto, e o tempo aumenta até 15 minutos.
- **Política de senha:** 12 a 128 caracteres, sem ser igual ao usuário ou ao e-mail, sem repetir as 3 últimas; hash Argon2id.
- **Verificação de e-mail** e "esqueci minha senha" ativadas.
- **Eventos de login e de administração** gravados por 30 dias (Console → Events).
- **Roles de realm:** `usuario` e `administrador` (além de `desenvolvedor`, `gestor` e `suporte`, que a API não usa).
- **Client `fipid-api`** (confidencial, só service account com `manage-users`, `view-users` e `view-clients`), usado pela API do FipID, com as 10 permissões do catálogo como client roles (`pessoas.ver`, `cargos.gerenciar` etc.). O segredo é gerado na importação: copie em Console → Clients → `fipid-api` → Credentials para o `.env` da API.
- **Client `fipid-app`** (confidencial, PKCE S256) coloca `fipid-api` no `aud` do token, para a API aceitar; `fullScopeAllowed` desligado, com escopo só de `administrador`, `usuario` e das roles do `fipid-api`. O segredo também é gerado na importação (Credentials) e fica no servidor do front.
- **Client `avaliacao`** (Avaliação de Professores, `http://localhost:3002`): exemplo de sistema consumidor (`fipid.sistema=true`, roles `administrador` e `responder`, escopo só das próprias roles, sem `aud` `fipid-api`). Como registrar outro: `docs/guia-sistemas.md` no fipid-api.
- **Setores e cargos de exemplo** (grupos sob `setores`): DIR → Diretor (posição 90, todas as permissões do catálogo), CPA → Coordenadora (50, `avaliacao/administrador`), DISC → Aluno (0, `avaliacao/responder`).
- **E-mails de dev** vão para o Mailpit: http://localhost:8025. Nada sai para a internet.

> Não coloque `usuario` nas default roles do realm: a API atribui essa role ao criar a conta.
> A importação só acontece com o banco vazio. Para aplicar mudanças deste arquivo num ambiente que já existe: `docker compose down -v` e `docker compose up -d` (apaga os dados de dev).

### Comandos úteis

| Comando | O que faz |
|---|---|
| `docker compose ps` | Mostra os serviços em execução |
| `docker compose logs -f keycloak` | Acompanha os logs do Keycloak |
| `docker compose stop` | Para os containers, mantendo os dados |
| `docker compose up -d` | Sobe (ou retoma) os containers |
| `docker compose down` | Remove os containers, mantendo os dados |
| `docker compose down -v` | Remove containers **e apaga os dados** (volume) |

### Atenção

- O arquivo `.env` contém senhas e **nunca deve ser commitado** (já está no `.gitignore`).
- `docker compose down -v` apaga o banco do Keycloak, incluindo realms e usuários.
- O usuário e a senha do admin (`KC_ADMIN_USER` / `KC_ADMIN_PASSWORD`) só são aplicados na **primeira** inicialização com o banco vazio. Alterar o `.env` depois não muda a senha do admin existente.

### Solução de problemas

- **A página não abre logo após o `up`:** o Keycloak ainda está iniciando. Espere e confira os logs.
- **Erro de porta 8080 em uso:** outro programa ou container usa a porta. Pare-o ou rode `docker ps` para identificar.
- **O admin não entra:** o login do admin é em `http://localhost:8080/admin`, e não em `/realms/fipid-dev/...`. Confira também a senha usada na primeira inicialização.
- **Precisa recomeçar do zero (ambiente de dev):** `docker compose down -v` e depois `docker compose up -d`.

## Tema de login (FipID)

A tela de login usa o tema `fipid` (`infra/keycloak/themes/fipid/login`), que herda do `keycloak.v2` e muda só CSS, imagens e textos. Nenhum `.ftl` é sobrescrito, então atualizar o Keycloak não quebra as telas. Cores, fontes e regras de uso ficam em `docs/identidade-visual.md` no repositório `fipid-front`.

- `resources/css/fipid.css`: todo o visual (cores, fontes, cartão, fundo com o símbolo da logo).
- `resources/fonts/`: Archivo e Atkinson Hyperlegible Next em `.woff2`, com a licença OFL. Nada vem do Google Fonts nem de CDN.
- `resources/img/`: logo, símbolo e favicon.
- `messages/messages_pt_BR.properties`: só os textos que trocamos; o resto vem do Keycloak.

**Editar em dev:** o `docker-compose.yml` monta `infra/keycloak/themes` no container, e o `start-dev` não guarda cache de tema. Salve o arquivo e recarregue a página.

**Conferir:** `bash infra/keycloak/verificar-tema.sh [pasta]` sobe um stack descartável (`-p fipid-kc-teste`), confere que o login usa o `fipid.css` e está em `pt-BR`, tira screenshots em 1280 e 360 px e apaga o stack no final (`MANTER=1` para deixá-lo de pé). Precisa das portas 8080 e 8025 livres e do Node (usa `npx playwright`).

**Produção (Dokploy):** a imagem sai de `infra/keycloak/Dockerfile`, que embute o tema e roda `kc.sh build` (Postgres e health ligados).

- Build Type: **Dockerfile**, contexto `infra/keycloak`, Dockerfile `Dockerfile`.
- Comando: o padrão da imagem, `start --optimized`. **Sem** `--import-realm`: em produção o realm `fipid` já existe e é configurado pelo console.
- Variáveis: as de banco (`KC_DB_URL`, `KC_DB_USERNAME`, `KC_DB_PASSWORD`), `KC_HOSTNAME=https://authfipid-unifip.fireuau.online`, e, atrás do proxy do Dokploy (que termina o HTTPS), `KC_PROXY_HEADERS=xforwarded` e `KC_HTTP_ENABLED=true`.
- No realm `fipid`, escolha o tema em Realm settings → Themes → Login theme = `fipid` **e Email theme = `fipid`** (o `fipid-dev-realm.json` já traz os dois, mas o realm de produção é configurado à mão), e ligue a internacionalização com `pt-BR` padrão (Realm settings → Localization).
- Realm settings → General: **Display name** = `FipID` e **HTML display name** = `<div class="kc-logo-text"><span>FipID</span></div>` (igual ao `displayNameHtml` do `fipid-dev-realm.json`). Sem isso, a tela de login fica sem logo.
- **Política de senha e proteção contra força bruta iguais às do realm de dev**, porque os textos do login citam esses números. Em Authentication → Policies → Password policy: `length(12) and maxLength(128) and notUsername and notEmail and passwordHistory(3) and hashAlgorithm(argon2)`. Em Realm settings → Security defenses → Brute force detection: ligado, estratégia `MULTIPLE`, `failureFactor` 5, `waitIncrementSeconds` 60, `maxFailureWaitSeconds` 900, `minimumQuickLoginWaitSeconds` 60, `quickLoginCheckMilliSeconds` 1000, `maxDeltaTimeSeconds` 43200, sem bloqueio permanente. Se algum valor mudar, atualize também `messages/messages_pt_BR.properties`.

### Trocar a imagem do Keycloak no Dokploy

Hoje a produção usa a imagem oficial `quay.io/keycloak/keycloak:26.8.1` com Command `/opt/keycloak/bin/kc.sh` e Args `start`. Para usar a imagem do repositório (com o tema):

1. **Backup antes de tudo.** No terminal do Postgres no Dokploy (ou `docker exec -it <container-postgres> sh`): `pg_dump -U <usuario> -Fc <banco_do_keycloak> > /tmp/keycloak.dump`, e copie o arquivo para fora do container (`docker cp <container-postgres>:/tmp/keycloak.dump .`). Confirme que a tag atual é `26.8.1`: a imagem nova usa a mesma versão, então não há migração de schema.
2. **Dokploy → Provider:** Git (repositório e branch), Build Type **Dockerfile**, Docker File `Dockerfile`, Docker Context Path / Build Path `infra/keycloak`.
3. **Advanced → Run Command:** **apague** Command e Args. Assim roda o padrão da imagem, `start --optimized`. Se deixar `kc.sh start`, funciona, mas reconstrói o Keycloak a cada início.
4. **Opções de build já estão na imagem** (`KC_DB`, `KC_HEALTH_ENABLED`). Variáveis de build como `KC_FEATURES`, `KC_METRICS_ENABLED`, `KC_HTTP_RELATIVE_PATH` e `KC_CACHE*` definidas no Dokploy são ignoradas com um aviso sob `--optimized`; se um dia precisar delas, coloque no `ENV` do estágio de build do Dockerfile. As de execução (`KC_DB_URL`, `KC_HOSTNAME`, `KC_PROXY_HEADERS`, `KC_HTTP_ENABLED`, senhas) continuam valendo.
5. **Health** fica na porta de gerenciamento 9000 (`/health/ready`), não na 8080. A imagem não tem `curl`.
6. **Depois do deploy:** o log não tem o aviso "build time options differ"; a tela de login mostra o logo; um e-mail de teste de "esqueci minha senha" mostra o logo (a URL da logo responde 200 no host público).
7. **Rollback:** volte o Dokploy para a imagem `quay.io/keycloak/keycloak:26.8.1` com Command `/opt/keycloak/bin/kc.sh` e Args `start`, no mesmo banco.

## Tema de e-mail (FipID)

Os e-mails do Keycloak ("Crie sua senha do FipID", confirmar e-mail, esqueci minha senha) usam o tema `fipid` em `infra/keycloak/themes/fipid/email`: layout em tabelas com estilos inline (funciona no Gmail, sem CSS externo nem fontes web) e versão em texto puro. Textos em `email/messages/`.

- **Logo:** é uma imagem servida pelo próprio Keycloak (`/resources/00000/login/fipid/img/logo.png`), com o endereço público montado a partir do link do e-mail. Por isso o `KC_HOSTNAME` de produção precisa estar certo e acessível pela internet (o Gmail busca a imagem por um proxy). Para usar outro endereço, preencha `logoUrl` em `email/theme.properties`.
- **Produção:** Realm settings → Themes → Email theme = `fipid`. Sem isso, os e-mails saem no padrão do Keycloak.
- **Conferir:** o `verificar-tema.sh` também cria um usuário de teste, dispara o e-mail de primeiro acesso, lê no Mailpit e salva o HTML e o screenshot na pasta de saída.

## Como contribuir

- Crie uma branch por tarefa, a partir da branch principal da equipe (por exemplo, `feature/nome-da-tarefa`).
- Use mensagens de commit padronizadas: `feat:`, `fix:`, `docs:`.
- Abra um Pull Request e peça revisão de outro integrante antes do merge.
- Nunca faça commit do `.env` nem de senhas reais.