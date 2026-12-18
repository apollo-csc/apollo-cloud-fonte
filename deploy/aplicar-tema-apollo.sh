#!/bin/bash
# Aplica a identidade Apollo (fundo novo + logo nova + tema claro) numa instancia.
# Uso: bash /opt/apollo-cloud/aplicar-tema-apollo.sh <container>
set -e
C="$1"; [ -z "$C" ] && { echo "uso: $0 <container>"; exit 1; }
T=/var/www/html/themes/apollo/core/img
A=/var/www/html/custom_apps/apollo_theme
occ() { docker exec -u www-data "$C" php occ "$@"; }

echo "--- [$C] 1/6 assets do tema legado"
for f in cloud-login-bg-blur.webp cloud-login-bg-blur-light.webp \
         apollocloud-icone.png apollocloud-lockup-verde-bicolor.png apollocloud-lockup-preto.png; do
  docker cp "/tmp/$f" "$C:$T/$f" >/dev/null
done
docker exec "$C" rm -f "$T/cloud-icone-verde-512.png" || true
docker exec "$C" chown -R www-data:www-data "$T"

echo "--- [$C] 2/6 CSS (info.xml fica por ultimo, p/ nao abrir janela de 503)"
docker cp /tmp/apollo.css "$C:$A/css/apollo.css" >/dev/null
docker exec "$C" chown www-data:www-data "$A/css/apollo.css"

echo "--- [$C] 3/6 slots do theming"
for f in cloud-login-bg.webp apollocloud-icone.png apollocloud-lockup-verde-bicolor.png; do
  docker cp "/tmp/$f" "$C:/tmp/$f" >/dev/null
done
occ theming:config background  /tmp/cloud-login-bg.webp
occ theming:config background_color "#093315"   # background recalcula a cor dominante
occ theming:config logoheader  /tmp/apollocloud-icone.png
occ theming:config logo        /tmp/apollocloud-lockup-verde-bicolor.png

echo "--- [$C] 4/6 fixando tema escuro por usuario (ANTES de liberar a escolha)"
N=0
# ⚠️ nomes com espaco: --output=json + while IFS= read -r (nunca for-in)
occ user:list --output=json | python3 -c "import json,sys;[print(u) for u in json.load(sys.stdin)]" \
 | while IFS= read -r u; do
     occ user:setting "$u" theming enabled-themes '["dark"]' >/dev/null
     N=$((N+1)); echo "    fixado: $u"
   done

echo "--- [$C] 5/6 liberando a escolha de tema"
occ config:system:delete enforce_theme || true

echo "--- [$C] 6/6 info.xml + upgrade"
docker cp /tmp/info.xml "$C:$A/appinfo/info.xml" >/dev/null
docker exec "$C" chown www-data:www-data "$A/appinfo/info.xml"
occ upgrade | tail -3
echo "--- [$C] CONCLUIDO"
