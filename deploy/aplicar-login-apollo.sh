#!/bin/bash
# Propaga a tela de login nova (split ApolloAuth/ApolloMail) numa instancia.
# Pressupoe que o tema base ja foi aplicado (aplicar-tema-apollo.sh). Idempotente.
# Uso: bash /opt/apollo-cloud/aplicar-login-apollo.sh <container>
set -e
C="$1"; [ -z "$C" ] && { echo "uso: $0 <container>"; exit 1; }
T=/var/www/html/themes/apollo/core; A=/var/www/html/custom_apps/apollo_theme
occ() { docker exec -u www-data "$C" php occ "$@"; }

echo "--- [$C] assets do login"
docker cp /tmp/apollocloud-login-painel.webp "$C:$T/img/apollocloud-login-painel.webp" >/dev/null
docker cp /tmp/apollocloud-lockup-verde.png  "$C:$T/img/apollocloud-lockup-verde.png"  >/dev/null
docker cp /tmp/apolloauth-icone.png          "$C:$T/img/apolloauth-icone.png"          >/dev/null
docker cp /tmp/JetBrainsMono-Variable.ttf    "$C:$T/fonts/JetBrainsMono-Variable.ttf"  >/dev/null

echo "--- [$C] CSS (info.xml + upgrade por ultimo, p/ janela de 503 minima)"
docker cp /tmp/apollo.css "$C:$A/css/apollo.css" >/dev/null

docker exec "$C" chown -R www-data:www-data "$T" "$A/css/apollo.css"

echo "--- [$C] info.xml + upgrade"
docker cp /tmp/info.xml "$C:$A/appinfo/info.xml" >/dev/null
docker exec "$C" chown www-data:www-data "$A/appinfo/info.xml"
occ upgrade | tail -2
echo "--- [$C] OK"
