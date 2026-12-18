#!/usr/bin/env bash
# =============================================================================
# fix-no-sample-content.sh — Apollo Cloud: conta nova 100% VAZIA + limpeza admin
# =============================================================================
# Problema (12/jul/2026, prod DigitalOcean): a conta admin nasce na instalação
# do Nextcloud, ANTES da FASE 2 do instalador — então veio com o skeleton
# inteiro (Documents/Photos/Templates/Readme.md "Welcome to Nextcloud" etc.).
# Além disso o NC 30/31 ganhou DOIS geradores que o instalador não desligava,
# ambos do app dav e disparados no PRIMEIRO LOGIN de cada usuário:
#   - evento de exemplo no Calendar ("Example event - open me!")
#   - contato de exemplo no Contacts ("Leon Green")
#
# O que este script faz (IDEMPOTENTE — pode re-rodar):
#   A) desliga TODA geração de conteúdo p/ contas novas:
#        skeletondirectory="" · templatedirectory="" ·
#        dav/create_example_event=no · dav/enableDefaultContact=no
#      (fonte: docs oficiais Groupware do NC — chaves do app dav)
#   B) apaga da conta admin SOMENTE a lista exata de itens do skeleton
#      (nada além disso) + files:scan p/ reconciliar o filecache
#   C) remove o evento e o contato de exemplo do admin via CalDavBackend/
#      CardDavBackend (API interna — mantém sync-tokens/changes corretos,
#      clientes CalDAV/CardDAV sincronizados também removem)
#
# USO (no servidor, ou no lab):
#   bash fix-no-sample-content.sh                     # auto-detecta o container
#   CONTAINER=deploy-cloud-1 ADMIN_USER=admin bash fix-no-sample-content.sh
# =============================================================================
set -uo pipefail
export MSYS_NO_PATHCONV=1

ADMIN_USER="${ADMIN_USER:-admin}"

c()   { printf '\033[%sm' "$1"; }
log() { echo "$(c '1;32')[apollo]$(c 0) $*"; }
warn(){ echo "$(c '1;33')[apollo:warn]$(c 0) $*"; }
die() { echo "$(c '1;31')[apollo:ERRO]$(c 0) $*" >&2; exit 1; }

# ---------- Container: env > auto-detecção (imagem nextcloud*apache, exceto cron)
if [ -z "${CONTAINER:-}" ]; then
  CONTAINER=$(docker ps --format '{{.Names}}\t{{.Image}}' \
    | awk -F'\t' '$2 ~ /nextcloud/ && $1 !~ /cron/ {print $1; exit}')
fi
[ -n "$CONTAINER" ] || die "não achei container Nextcloud rodando — passe CONTAINER=<nome>"
log "container Nextcloud: $CONTAINER · usuário a limpar: $ADMIN_USER"

occ() { docker exec -u www-data "$CONTAINER" php occ "$@"; }

# aguarda o NC responder 'installed: true' com RETRY — NÃO abortar por hiccup transiente
# do occ (foi o que fez a limpeza do admin PULAR numa instância no lote de 14/jul → skeleton ficou)
_ok=0
for _i in $(seq 1 10); do
  if occ status 2>/dev/null | grep -q "installed: true"; then _ok=1; break; fi
  sleep 3
done
[ "$_ok" = 1 ] || die "occ status não respondeu 'installed: true' após ~30s"

# ---------- A) Configs: conta nova não ganha NADA -----------------------------
log "A) desligando geração de conteúdo p/ contas novas"
occ config:system:set skeletondirectory --value=""     # sem Documents/Photos/Readme.md etc.
occ config:system:set templatedirectory --value=""     # sem pasta Templates
occ config:app:set dav create_example_event --value=no # NC30+: sem "Example event - open me!"
occ config:app:set dav enableDefaultContact --value=no # NC31+: sem contato "Leon Green"
occ config:app:set spreed create_samples --value=false # reforço (já era o padrão)

# ---------- B) Arquivos de skeleton da conta admin ----------------------------
log "B) removendo itens de skeleton dos arquivos de $ADMIN_USER"
DATADIR=$(occ config:system:get datadirectory | tr -d '[:space:]')
[ -n "$DATADIR" ] || DATADIR=/var/www/html/data
SKEL_ITEMS=(
  "Documents" "Photos" "Templates"
  "Nextcloud.png" "Nextcloud intro.mp4" "Nextcloud Manual.pdf"
  "Readme.md" "Reasons to use Nextcloud.pdf" "Templates credits.md"
)
for item in "${SKEL_ITEMS[@]}"; do
  if docker exec -u www-data "$CONTAINER" test -e "$DATADIR/$ADMIN_USER/files/$item"; then
    docker exec -u www-data "$CONTAINER" rm -rf "$DATADIR/$ADMIN_USER/files/$item" \
      && log "  removido: $item" || warn "  falhou ao remover: $item"
  fi
done
# Pasta Talk (criada pelo spreed p/ anexos): só remove se estiver VAZIA — recria sozinha quando precisar
docker exec -u www-data "$CONTAINER" rmdir "$DATADIR/$ADMIN_USER/files/Talk" 2>/dev/null \
  && log "  removido: Talk (vazia)"
log "  files:scan $ADMIN_USER (reconciliando filecache)"
occ files:scan "$ADMIN_USER" >/dev/null || warn "files:scan falhou — rodar 'occ files:scan $ADMIN_USER' manualmente"
# Preferência órfã: 1º login gravou core/templateDirectory apontando p/ a pasta
# Templates que acabamos de apagar (mesmo caso da limpeza de 10/jul no lab)
occ user:setting "$ADMIN_USER" core templateDirectory --delete 2>/dev/null \
  && log "  preferência órfã core/templateDirectory removida"

# ---------- C) Evento e contato de exemplo do admin ---------------------------
log "C) removendo evento/contato de exemplo de $ADMIN_USER (via backends dav)"
docker exec -i -u www-data "$CONTAINER" php -- "$ADMIN_USER" <<'PHP'
<?php
require_once '/var/www/html/lib/base.php';
\OC_App::loadApp('dav'); // registra o autoloader do app (base.php sozinho não carrega apps)
$uid = $argv[1];
$principal = 'principals/users/' . $uid;

$cal = \OC::$server->get(\OCA\DAV\CalDAV\CalDavBackend::class);
foreach ($cal->getCalendarsForUser($principal) as $c) {
    foreach ($cal->getCalendarObjects($c['id']) as $o) {
        $obj = $cal->getCalendarObject($c['id'], $o['uri']);
        $data = $obj['calendardata'] ?? '';
        if (is_resource($data)) { $data = stream_get_contents($data); }
        if (stripos($data, 'Example event') !== false
            || stripos($data, 'Welcome to Nextcloud Calendar') !== false) {
            $cal->deleteCalendarObject($c['id'], $o['uri']);
            echo "  evento exemplo removido: {$c['uri']}/{$o['uri']}\n";
        }
    }
}

$card = \OC::$server->get(\OCA\DAV\CardDAV\CardDavBackend::class);
foreach ($card->getAddressBooksForUser($principal) as $b) {
    foreach ($card->getCards($b['id']) as $c2) {
        $data = $c2['carddata'] ?? '';
        if (is_resource($data)) { $data = stream_get_contents($data); }
        if (stripos($data, 'Leon Green') !== false) {
            $card->deleteCard($b['id'], $c2['uri']);
            echo "  contato exemplo removido: {$b['uri']}/{$c2['uri']}\n";
        }
    }
}
echo "  varredura dav concluída\n";
PHP
[ $? -eq 0 ] || warn "snippet dav falhou — apagar o evento/contato de exemplo pela UI"

# ---------- Verificação final --------------------------------------------------
log "Verificação:"
echo "  skeletondirectory      = '$(occ config:system:get skeletondirectory)'"
echo "  templatedirectory      = '$(occ config:system:get templatedirectory)'"
echo "  dav/create_example_event = $(occ config:app:get dav create_example_event)"
echo "  dav/enableDefaultContact = $(occ config:app:get dav enableDefaultContact)"
echo "  arquivos de $ADMIN_USER:"
docker exec -u www-data "$CONTAINER" ls -la "$DATADIR/$ADMIN_USER/files/" | sed 's/^/    /'
log "OK — contas novas nascem vazias; $ADMIN_USER limpo."
