#!/usr/bin/env bash
# =============================================================================
# install-apollo-cloud.sh  —  Instalador idempotente do servidor Apollo Cloud
# =============================================================================
# Reconstrói a instância Apollo Cloud (Nextcloud white-label) a partir de um
# Nextcloud LIMPO, aplicando toda a marca/apps/patches na ordem correta.
# Substitui a "narrativa" do DECISOES.md por um artefato reproduzível.
#
# Gerado a partir da extração multi-agente do DECISOES.md (jul/2026).
# É IDEMPOTENTE: pode ser re-executado; cada passo detecta "já feito".
#
# USO:
#   MODE=lab  ./install-apollo-cloud.sh          # valida local (HTTP, IdP em IP LAN)
#   MODE=prod DOMAIN=cloud.exemplo.com.br \
#            OFFICE_DOMAIN=office.exemplo.com.br \
#            OIDC_DISCOVERY=https://login.exemplo.com.br/application/o/apollo-cloud/.well-known/openid-configuration \
#            OIDC_SECRET=xxxxx  REDIS_PASS=yyyyy  ./install-apollo-cloud.sh
#
# Rodar de dentro de apps/cloud/deploy/ (usa os artefatos versionados aqui).
# No Windows/Git Bash os docker cp/exec já vêm com MSYS_NO_PATHCONV=1.
# =============================================================================
set -uo pipefail

# ---------- Configuração (env com defaults de lab) ----------
MODE="${MODE:-lab}"
CONTAINER="${CONTAINER:-apollo-cloud-cloud-1}"
REDIS="${REDIS:-apollo-cloud-cloud-redis-1}"
REDIS_PASS="${REDIS_PASS:-}"                       # vazio no lab (redis sem senha)
DOMAIN="${DOMAIN:-localhost:8081}"
OFFICE_DOMAIN="${OFFICE_DOMAIN:-}"                  # container Collabora dedicado (prod)
OIDC_CLIENTID="${OIDC_CLIENTID:-apollo-cloud}"
OIDC_SECRET="${OIDC_SECRET:-CHANGE_ME}"
OIDC_DISCOVERY="${OIDC_DISCOVERY:-http://127.0.0.1:9000/application/o/apollo-cloud/.well-known/openid-configuration}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BRAND="$HERE/../brand"

export MSYS_NO_PATHCONV=1

# App pins (reprodutibilidade — o appstore instala o latest; travar estes é TODO)
declare -A APP_VER=( [user_oidc]=8.10.1 [spreed]=23.0.8 [calendar]=6.5.0 [contacts]=8.7.3 [richdocuments]=10.2.0 )

# ---------- Helpers ----------
c()   { printf '\033[%sm' "$1"; }
log() { echo "$(c '1;32')[apollo]$(c 0) $*"; }
warn(){ echo "$(c '1;33')[apollo:warn]$(c 0) $*"; }
die() { echo "$(c '1;31')[apollo:ERRO]$(c 0) $*" >&2; exit 1; }
occ() { docker exec -u www-data "$CONTAINER" php occ "$@"; }
occq(){ occ "$@" >/dev/null 2>&1; }            # silencioso
# No Git Bash o docker.exe (Windows) não entende o path de origem '/c/Users/...';
# converte só a ORIGEM p/ formato Windows (C:/Users/...). Em Linux/prod é no-op.
winpath(){ if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else echo "$1"; fi; }
dcp() { docker cp "$(winpath "$1")" "$CONTAINER:$2"; }   # host -> container
chwn(){ docker exec "$CONTAINER" chown -R www-data:www-data "$1"; }
redis_cli(){ if [ -n "$REDIS_PASS" ]; then docker exec "$REDIS" redis-cli -a "$REDIS_PASS" "$@"; else docker exec "$REDIS" redis-cli "$@"; fi; }
app_installed(){ occ app:list 2>/dev/null | grep -qiE "^\s*- $1:"; }

# =============================================================================
wait_for_nc() {
  log "Aguardando o Nextcloud responder (occ status)..."
  for i in $(seq 1 40); do
    if occ status 2>/dev/null | grep -q "installed: true"; then log "Nextcloud pronto."; return 0; fi
    sleep 3
  done
  die "Nextcloud não respondeu a occ status. Ele está instalado e o container '$CONTAINER' de pé?"
}

# ---------- FASE 1 — Apps (ANTES dos patches e do appstoreenabled=false) ----------
fase_apps() {
  log "FASE 1 — instalando apps (versões-alvo: ${APP_VER[*]})"
  for app in user_oidc spreed calendar contacts richdocuments; do
    if app_installed "$app"; then log "  $app já instalado (pulando)"; else
      log "  app:install $app (alvo ${APP_VER[$app]})"
      occ app:install "$app" || warn "  app:install $app falhou — conferir appstore/versão"
    fi
    # Pin-check: o appstore serve o latest compatível — avisar se divergir da versão validada
    got=$(occ config:app:get "$app" installed_version 2>/dev/null | tr -d '[:space:]')
    want="${APP_VER[$app]}"
    if [ -n "$got" ] && [ -n "$want" ] && [ "$got" != "$want" ]; then
      warn "  ⚠ $app: instalado $got (validado: $want) — appstore mudou; revalidar patches/ícones se a diferença for major"
    fi
  done
  # richdocumentscode: SÓ LAB (Collabora embutido). Em prod = container dedicado.
  if [ "$MODE" = lab ]; then
    if app_installed richdocumentscode; then log "  richdocumentscode já instalado"; else
      log "  app:install richdocumentscode (Collabora EMBUTIDO — só lab)"; occ app:install richdocumentscode || warn "  falhou"
    fi
  else
    warn "  PROD: NÃO instalar richdocumentscode. Suba um container Collabora dedicado e aponte:"
    warn "        occ config:app:set richdocuments wopi_url --value=https://$OFFICE_DOMAIN"
    [ -n "$OFFICE_DOMAIN" ] && occ config:app:set richdocuments wopi_url --value="https://$OFFICE_DOMAIN"
  fi
  # Limpeza white-label: sem assistente de 1ª execução
  occq app:disable firstrunwizard && log "  firstrunwizard desativado"
  # Auditoria 12/jul: apps que falam com/da Nextcloud — anúncios deles nas
  # notificações, telemetria de uso, e a página "Suporte" (upsell de assinatura).
  # updatenotification FICA (decisão consciente — segurança); recommendations fica (funcional, sem marca).
  for vapp in nextcloud_announcements survey_client support; do
    occq app:disable "$vapp" && log "  $vapp desativado (white-label)"
  done
  # NÃO desativar updatenotification (decisão consciente — implicação de segurança)
}

# ---------- Flags de LAB (cedo — o SSO no lab depende deles) ----------
fase_lab_flags() {
  [ "$MODE" = lab ] || { log "[PROD] debug e allow_local_remote_servers ficam OFF/default (TLS + domínio real)"; return 0; }
  warn "[LAB] debug=true + allow_local_remote_servers=true (OIDC sobre HTTP + IdP em IP privado)"
  occ config:system:set debug --value=true --type=boolean
  occ config:system:set allow_local_remote_servers --value=true --type=boolean
}

# ---------- FASE 2 — Config de sistema (hardening + white-label) ----------
fase_config() {
  log "FASE 2 — config de sistema (hardening + white-label)"
  occ config:system:set skeletondirectory --value=""                       # contas novas vazias (Documents/Photos/Readme.md…)
  occ config:system:set templatedirectory --value=""                       # nem a pasta Templates
  occ config:app:set dav create_example_event --value=no                   # NC30+: sem "Example event - open me!" no 1º login
  occ config:app:set dav enableDefaultContact --value=no                   # NC31+: sem contato exemplo "Leon Green" no 1º login
  occ config:app:set spreed create_samples --value=false                   # (spreed já instalado)
  occ config:app:set spreed changelog --value=no                           # STRING 'no', não booleano
  occ config:app:set spreed create_note_to_self --value=no                 # decisão final: desligar
  occ config:system:set upgrade.disable-web --value=true --type=boolean    # sem updater web (Apollo atualiza via CLI)
  occ config:app:set updatenotification notify_groups --value="[]"         # aviso de update SÓ na Visão geral do admin; NOTIFICAÇÃO (que fala "Nextcloud") p/ ninguém
  # Nomes compatíveis com Windows DESDE O NASCIMENTO (24/ago/2026): sem isso, Mac/web
  # criam pasta com espaço no fim ou ":" no nome → sobe normal e fica INVISÍVEL em
  # todo PC Windows ("pasta que não vincula"). Com o enforce, o servidor recusa na
  # hora com erro claro — mesma regra do OneDrive/SharePoint. Em instância antiga,
  # rodar também: occ files:sanitize-filenames (com --dry-run antes).
  occ files:windows-compatible-filenames --enable
  # Produto 100% pt-BR (25/ago/2026, decisao da direção): forca portugues p/ TODOS
  # (force_language remove o seletor de idioma) + locale e regiao de telefone BR.
  # Vale p/ web e e-mails gerados; o cliente desktop segue o idioma do SO (ver E6).
  occ config:system:set default_language --value=pt_BR
  occ config:system:set force_language --value=pt_BR
  occ config:system:set default_locale --value=pt_BR
  occ config:system:set default_phone_region --value=BR
  # ⚠️ enforce_theme=dark REMOVIDO em 22/jul/2026: o motivo original ("placeholder
  # branco some no modo claro") era o logoheader — ícone BRANCO sobre fundo claro.
  # O apollo_theme agora troca o logoheader pela versão verde e usa a arte clara
  # no tema claro, então o claro é utilizável e o usuário pode escolher.
  # Sem enforce_theme, quem não escolher segue o tema do DISPOSITIVO. Para fixar
  # escuro como padrão numa instância (foi o caso da hq), setar por usuário:
  #   occ user:setting <uid> theming enabled-themes '["dark"]'
  occ config:system:delete enforce_theme 2>/dev/null || true
  # Isolamento multi-tenant: cada empresa = um grupo; usuários só enxergam/compartilham dentro do próprio grupo
  occ config:app:set core shareapi_allow_share_dialog_user_enumeration --value=yes
  occ config:app:set core shareapi_restrict_user_enumeration_to_group --value=yes
  occ config:app:set core shareapi_restrict_user_enumeration_full_match --value=no
  occ config:app:set core shareapi_only_share_with_group_members --value=yes
}

# ---------- FASE 2b — Conta admin sem amostras ----------
# A conta admin nasce na instalação do NC, ANTES da FASE 2 — então ela já vem
# com skeleton + evento/contato de exemplo. Delegamos ao script dedicado
# (idempotente; também serve de correção avulsa em instâncias já no ar).
fase_limpa_admin() {
  log "FASE 2b — limpando amostras da conta admin (skeleton + evento/contato exemplo)"
  if [ -f "$HERE/fix-no-sample-content.sh" ]; then
    CONTAINER="$CONTAINER" ADMIN_USER="${ADMIN_USER:-admin}" bash "$HERE/fix-no-sample-content.sh" \
      || warn "fix-no-sample-content.sh falhou — rodar manualmente"
  else
    warn "fix-no-sample-content.sh não encontrado ao lado do instalador — admin fica com as amostras"
  fi
}

# ---------- FASE 2c — Par de admins padrão (13/jul) ----------
# apollo-admin = admin real (grupo admin, SÓ Apollo — nasce no compose).
# admin        = admin do CONTRATANTE, subadmin do grupo dos funcionários
#                (gerencia as contas dele; não vê versão/apps/sistema).
# Senha: CLIENT_ADMIN_PASS ou gerada (gravada em CRED_FILE se definido).
fase_admins() {
  # Modelo instância-por-cliente (Caminho B): o admin real é o do compose (<slug>-admin),
  # a caixa é isolada -> NÃO criar o par apollo-admin/admin-subadmin do modelo compartilhado.
  [ "${SKIP_CLIENT_ADMIN:-0}" = 1 ] && { log "FASE 2c pulada (SKIP_CLIENT_ADMIN=1 — instância-por-cliente; admin real = o do compose)"; return 0; }
  log "FASE 2c — par de admins (apollo-admin + admin subadmin de '${CLIENT_GROUP:-funcionarios}')"
  if [ -f "$HERE/mk-client-admin.sh" ]; then
    CONTAINER="$CONTAINER" CLIENT_ADMIN="${CLIENT_ADMIN:-admin}" \
      CLIENT_GROUP="${CLIENT_GROUP:-funcionarios}" \
      CLIENT_ADMIN_PASS="${CLIENT_ADMIN_PASS:-}" CRED_FILE="${CRED_FILE:-}" \
      bash "$HERE/mk-client-admin.sh" || warn "mk-client-admin.sh falhou — criar o admin do contratante manualmente"
  else
    warn "mk-client-admin.sh ausente — sem admin do contratante"
  fi
}

# ---------- appstoreenabled=false — POR ÚLTIMO (senão os app:install falhariam) ----------
appstore_off() {
  occ config:system:set appstoreenabled --value=false --type=boolean
  log "appstoreenabled=false (apps via occ, sem loja na UI)"
}

# ---------- FASE 3 — Theming (identidade base) ----------
fase_theming() {
  log "FASE 3 — theming (identidade base Apollo)"
  occ theming:config name "Apollo Cloud"
  occ theming:config slogan "Um banco seguro para seus dados!"
  occ theming:config primary_color "#2FE68C"
  # Auditoria 12/jul: sem estes dois, o login expõe baseUrl=nextcloud.com (link
  # do rodapé) e productName="Nextcloud" no estado inicial do JS
  occ theming:config url "https://apollocloud.com.br"
  occ config:app:set theming productName --value="Apollo Cloud"
  # Links de download dos clientes (senão syncClientUrl aponta p/ nextcloud.com/install;
  # trocar pela página real de downloads Apollo quando existir)
  for _ck in customclient_desktop customclient_android customclient_ios customclient_fdroid; do
    occ config:app:set theming "$_ck" --value="https://apollocloud.com.br"
  done
  # Copiar os assets de marca p/ /tmp do container e apontar cada slot
  # Logo nova (nuvem em camadas, jul/2026). O lockup BICOLOR tem "Apollo" branco
  # → serve o tema escuro; no claro o apollo_theme troca pelo lockup preto.
  # O ícone verde funciona nos DOIS temas (por isso o header não tem variante).
  dcp "$BRAND/apollocloud-lockup-verde-bicolor.png" /tmp/ && occ theming:config logo       /tmp/apollocloud-lockup-verde-bicolor.png
  dcp "$BRAND/apollocloud-icone.png"                /tmp/ && occ theming:config logoheader /tmp/apollocloud-icone.png
  dcp "$BRAND/cloud-login-bg.webp"          /tmp/  && occ theming:config background  /tmp/cloud-login-bg.webp
  # ⚠️ background RECALCULA a cor dominante → restaurar o valor de marca DEPOIS
  occ theming:config background_color "#093315"
  # Favicon: precisa de ICO multi-size real (PNG cru quebra o grid do dashboard) — make-ico.php
  # Fonte = apollocloud-pwa-512.png (nuvem lisa FULL-BLEED transparente, a mesma do PWA)
  # — NÃO usar a brand/apollocloud-icone.png crua aqui: ela tem 81px de margem
  #   lateral (ocupa 84% da largura) e a nuvem sairia ~16% menor no 16px. O
  #   apollocloud-pwa-512.png já é a mesma arte com as margens recortadas.
  if docker exec "$CONTAINER" test -f /tmp/favicon-apollo.ico 2>/dev/null; then :; else
    if [ -f "$HERE/make-ico.php" ] && [ -f "$HERE/theme-apollo/core/img/apollocloud-pwa-512.png" ]; then
      dcp "$HERE/theme-apollo/core/img/apollocloud-pwa-512.png" /tmp/  && dcp "$HERE/make-ico.php" /tmp/
      docker exec -u www-data "$CONTAINER" sh -c 'php /tmp/make-ico.php /tmp/apollocloud-pwa-512.png /tmp/favicon-apollo.ico'
    else warn "  make-ico.php ou theme-apollo/core/img/apollocloud-pwa-512.png ausente — favicon não gerado (TODO)"; fi
  fi
  docker exec "$CONTAINER" test -f /tmp/favicon-apollo.ico && occ theming:config favicon /tmp/favicon-apollo.ico
  occ theming:config disable-user-theming true                              # marca fixa; usuário só claro/escuro
  # PWA: a tela de LOGIN usa o manifest ESTÁTICO do core (/core/img/manifest.json), não o do theming.
  # Sobrepomos com o da marca (nome "ApolloCloud" + ícone nuvem verde themes/apollo/core/img/apollocloud-pwa-512.png,
  # que é copiado pela FASE 5 junto com o tema legado). Senão o PWA aparece como "Nextcloud" + logo azul.
  [ -f "$HERE/apollo-manifest.json" ] && dcp "$HERE/apollo-manifest.json" /var/www/html/core/img/manifest.json && chwn /var/www/html/core/img/manifest.json && log "  PWA manifest da marca aplicado (/core/img/manifest.json)"
}

# ---------- FASE 4 — SSO (provider user_oidc / Autentikey) ----------
fase_sso() {
  [ "${SKIP_SSO:-0}" = 1 ] && { warn "FASE 4 — SSO pulado (SKIP_SSO=1; sem Authentik neste servidor)"; return 0; }
  log "FASE 4 — SSO (provider Autentikey via user_oidc)"
  # ⚠️ IRREVERSÍVEL: --unique-uid=0 + --mapping-uid=preferred_username DEVE ser fixado
  #    ANTES de qualquer usuário logar (mudar depois duplica contas).
  if occ user_oidc:provider Autentikey \
        --clientid="$OIDC_CLIENTID" --clientsecret="$OIDC_SECRET" \
        --discoveryuri="$OIDC_DISCOVERY" \
        --scope="openid email profile" \
        --mapping-display-name=name --mapping-email=email \
        --group-provisioning=1 --mapping-groups=groups \
        --unique-uid=0 --mapping-uid=preferred_username ; then
    log "  provider Autentikey configurado"
  else warn "  provider já existe ou falhou (idempotência: user_oidc:provider atualiza se existir)"; fi
  [ "$MODE" = prod ] && warn "  ⚠️ PENDÊNCIA: corrigir no Authentik o mapping app-cloud-admin → NÃO cair no grupo admin REAL do NC (deve ser subadmin)."
}

# ---------- FASE 5 — Assets (tema legado + app apollo_theme) ----------
fase_assets() {
  log "FASE 5 — assets (tema themes/apollo + app apollo_theme)"
  # Tema legado (ícones <img> + fontes) — sobrevive a upgrade (entrypoint exclui /themes)
  dcp "$HERE/theme-apollo" "/var/www/html/themes/apollo" && chwn /var/www/html/themes/apollo
  occ config:system:set theme --value apollo
  # App de CSS/JS da marca (custom_apps sobrevive a upgrade)
  dcp "$HERE/apollo_theme" "/var/www/html/custom_apps/apollo_theme" && chwn /var/www/html/custom_apps/apollo_theme
  occq app:enable apollo_theme && log "  apollo_theme habilitado"
}

# ---------- FASE 6 — Patches PHP (idempotentes; graceful vem na finalização) ----------
fase_patches() {
  log "FASE 6 — patches PHP (idempotentes)"
  for p in patch-theming-branding.php patch-spreed-notetoself.php patch-spreed-note-avatar.php patch-mail-darkmode.php; do
    if [ -f "$HERE/$p" ]; then
      dcp "$HERE/$p" /tmp/ && docker exec -u www-data "$CONTAINER" sh -c "php /tmp/$p" && log "  aplicado: $p"
    else warn "  ausente: $p"; fi
  done
  # patch de l10n do privacy (bash com sed idempotente)
  [ -f "$HERE/patch-privacy-l10n.sh" ] && bash "$HERE/patch-privacy-l10n.sh" "$CONTAINER" && log "  aplicado: patch-privacy-l10n.sh"
  # patch de l10n de marca (settings/notifications/richdocuments — auditoria 12/jul)
  [ -f "$HERE/patch-brand-l10n.sh" ] && sh "$HERE/patch-brand-l10n.sh" "$CONTAINER" && log "  aplicado: patch-brand-l10n.sh"
  # Cards Apollo da home do Talk (era passo manual do lab — prod 12/jul subiu azul por faltar aqui)
  if [ -f "$HERE/apply-talk-cards.sh" ]; then
    CONTAINER="$CONTAINER" bash "$HERE/apply-talk-cards.sh" || warn "  apply-talk-cards.sh falhou"
  else warn "  apply-talk-cards.sh ausente — cards do Talk ficam azuis (stock)"; fi
}

# ---------- FASE 7 — Finalização (opcache, cache, cachebuster) ----------
fase_final() {
  log "FASE 7 — finalização (opcache + cache + cachebuster)"
  docker exec "$CONTAINER" apachectl -k graceful && log "  apache graceful (opcache limpo após patches)"   # OBRIGATÓRIO após patch-*.php
  docker exec -u www-data "$CONTAINER" sh -c 'rm -f /var/www/html/data/appdata_*/theming/global/*/touchIcon-* /var/www/html/data/appdata_*/theming/global/*/favIcon-* 2>/dev/null' || true
  occ config:app:set theming cachebuster --value=1                          # core theming (NÃO o theming_customcss aposentado)
  redis_cli FLUSHALL >/dev/null && log "  redis FLUSHALL"                    # após theme + cachebuster
  # occ upgrade só é necessário em REDEPLOY (bump da <version> do apollo_theme); no zero, o app:enable já fixa
  log "Concluído. Acesse: $([ "$MODE" = lab ] && echo http://$DOMAIN || echo https://$DOMAIN)"
}

# =============================================================================
main() {
  log "Instalando Apollo Cloud — MODE=$MODE · container=$CONTAINER · domínio=$DOMAIN"
  command -v docker >/dev/null || die "docker não encontrado."
  docker inspect "$CONTAINER" >/dev/null 2>&1 || die "container '$CONTAINER' não existe (suba o docker-compose antes)."
  wait_for_nc
  fase_lab_flags   # [lab] debug + allow_local_remote_servers — o SSO (fase 4) depende deles
  fase_apps        # app:install (appstore ainda ON)
  fase_config      # skeleton/templates OFF, dav sem exemplos, spreed configs, upgrade.disable-web
  fase_limpa_admin # admin nasce ANTES da fase_config → tirar skeleton + evento/contato exemplo dela
  fase_admins      # apollo-admin (grupo admin) + admin do contratante (subadmin do grupo de funcionários)
  fase_theming     # theming:config aponta os assets do brand/
  fase_assets      # copia themes/apollo (o patch-spreed-note-avatar depende do PNG do tema) + apollo_theme
  fase_patches     # depois dos apps + do theme-apollo
  fase_sso         # depois de user_oidc + dos flags de lab
  fase_final       # graceful (após patches) + cachebuster + FLUSHALL
  appstore_off     # POR ÚLTIMO — depois de todos os app:install
}
main "$@"
