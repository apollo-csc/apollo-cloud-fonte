# Imagem do Apollo Cloud: a oficial do Nextcloud + ffmpeg (18/11/2026).
# O ffmpeg é o que gera a miniatura dos vídeos (provider OC\Preview\Movie);
# a imagem oficial não traz. Ao subir a versão do Nextcloud, troque NC_VERSION
# aqui e a tag nos compose (create-client.sh, docker-compose.hq.yml).
#
# Build (no servidor):
#   docker build --build-arg NC_VERSION=33.0.11 -t apollo-nextcloud:33.0.11-apache deploy/imagem-nextcloud
ARG NC_VERSION=33.0.11
FROM nextcloud:${NC_VERSION}-apache
RUN apt-get update \
 && apt-get install -y --no-install-recommends ffmpeg \
 && rm -rf /var/lib/apt/lists/*
