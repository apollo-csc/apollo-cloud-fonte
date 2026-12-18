#!/bin/sh
# Apollo Cloud — rebrand do texto da tela "Privacidade" (app privacy, l10n pt_BR).
# Troca "Na Nextcloud acreditamos…" / "O Nextcloud protege…" -> "Apollo Cloud" na
# TRADUÇÃO (o valor pt_BR). A CHAVE inglesa fica intacta — ela é o id de lookup do
# t('privacy', …); mudá-la quebraria a tradução inteira.
# ⚠️ O app privacy é shipped (apps/) — upgrade do Nextcloud SOBRESCREVE os l10n.
#    Reaplicar este script após todo upgrade (idempotente: sed sem match = no-op).
# Uso (Git Bash/sh, host):  sh patch-privacy-l10n.sh [container]
C="${1:-apollo-cloud-cloud-1}"
for f in /var/www/html/apps/privacy/l10n/pt_BR.js /var/www/html/apps/privacy/l10n/pt_BR.json; do
  docker exec -u www-data "$C" sh -c "sed -i 's/Na Nextcloud acreditamos/Na Apollo Cloud acreditamos/; s/O Nextcloud protege/O Apollo Cloud protege/' $f && grep -c 'Apollo Cloud acreditamos' $f"
done
