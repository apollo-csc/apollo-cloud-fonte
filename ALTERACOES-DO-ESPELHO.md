# Alterações desta cópia em relação ao repositório interno

Versão: **33.0.11-apollo-1.0.40**. Esta cópia é gerada a partir do repositório interno do
Apollo Cloud. O código que roda é o mesmo; só mudam:

1. **Arquivos que não vão**: arquivos de servidor e operação (docker-compose,
   Caddyfile, modelos de `.env`, backups, criação de instâncias de clientes,
   notas internas, sites e manuais). Não são código do Apollo Cloud.
2. **Textos em comentários e exemplos**: endereços de servidor, caminhos internos e
   nomes de containers trocados por exemplos (`exemplo.com.br`, `127.0.0.1`,
   `/opt/apollo-cloud/`, `<container>`); nomes de pessoas e de clientes em
   comentários trocados por termos genéricos.
3. **Caminhos locais** dos geradores (`deploy/build-*.py`) trocados por
   `CAMINHO/DA/BIBLIOTECA/...`: ajuste para a sua pasta antes de rodar.
4. **Acrescentados**: `COPYING` (texto da AGPL-3.0), `README.md` e este arquivo.
5. **Histórico**: um commit por versão, marcado com a tag da versão.

## Origem desta versão (33.0.11-apollo-1.0.40)

Esta é a versão que roda nas instâncias que ficaram no `apollo_theme` 1.0.40.

- **`deploy/apollo_theme/`** é cópia exata do app em produção (7 arquivos, iguais
  nas instâncias), salvo um comentário de `js/apollo-viewer-zoom.mjs` em que o
  nome de um cliente foi trocado por "um cliente" (item 2 acima). Ele corresponde ao repositório interno no commit de 16/09/2026,
  mais uma correção aplicada direto em produção em 18/11/2026, sem mudar a versão:
  `js/apollo-viewer-zoom.mjs` (o trackpad não amplia a imagem sem querer) e as
  duas linhas que o carregam em `lib/Listeners/BeforeTemplateRenderedListener.php`.
- **O resto** (`deploy/` e `brand/`) vem do mesmo commit de 16/09/2026.
  **Não é possível garantir** que os scripts de instalação, os patches do
  Nextcloud e a montagem da imagem sejam exatamente os aplicados nessas
  instâncias: eles rodam uma vez, na instalação ou na atualização, e não
  deixam uma cópia para comparar. Nessa época o repositório fixava o Nextcloud
  33.0.6, e as instâncias estão no 33.0.11. O script de montagem da imagem
  (`imagem-nextcloud/`) e o de pós-atualização só entraram depois e não estão aqui.
