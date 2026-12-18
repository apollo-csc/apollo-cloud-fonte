#!/bin/sh
# Apollo Cloud — rebrand de strings pt_BR que citam "Nextcloud" (auditoria 12/jul).
# Troca APENAS os VALORES traduzidos (regex pega o trecho após ':'); as CHAVES
# inglesas ficam intactas — são o id de lookup do t(); mudá-las quebra a tradução.
# Cobre: settings (título/aba da Ajuda, dica de 2FA), notifications ("requer
# Nextcloud Talk"), richdocuments ("Nextcloud Office" → "Apollo Office", incl.
# o rótulo da seção no menu de configurações).
# ⚠️ settings/notifications são shipped (apps/) e richdocuments é da store
#    (custom_apps/) — upgrade SOBRESCREVE os l10n; reaplicar (idempotente).
# Uso (host): sh patch-brand-l10n.sh [container]
C="${1:-apollo-cloud-cloud-1}"
docker exec -i -u www-data "$C" php <<'PHP'
<?php
$jobs = [
  ['/var/www/html/apps/settings/l10n/pt_BR', [
    'ajuda do Nextcloud'   => 'ajuda do Apollo Cloud',
    'conectar ao Nextcloud' => 'conectar ao Apollo Cloud',
  ]],
  ['/var/www/html/apps/notifications/l10n/pt_BR', [
    'requer Nextcloud Talk' => 'requer o Talk',
  ]],
  ['/var/www/html/custom_apps/richdocuments/l10n/pt_BR', [
    'Nextcloud Office' => 'Apollo Office',
  ]],
];
foreach ($jobs as [$base, $map]) {
  foreach (['.js', '.json'] as $ext) {
    $f = $base . $ext;
    if (!file_exists($f)) { echo "  ausente: $f\n"; continue; }
    $s = file_get_contents($f);
    // só o lado do VALOR (após ':'): chaves inglesas nunca são tocadas
    $n = preg_replace_callback('/:(\s*)"((?:[^"\\\\]|\\\\.)*)"/', function ($m) use ($map) {
      $v = $m[2];
      foreach ($map as $de => $para) { $v = str_replace($de, $para, $v); }
      return ':' . $m[1] . '"' . $v . '"';
    }, $s);
    if ($n !== $s) { file_put_contents($f, $n); echo "  patch aplicado: $f\n"; }
    else { echo "  ok (nada a trocar): $f\n"; }
  }
}
PHP
