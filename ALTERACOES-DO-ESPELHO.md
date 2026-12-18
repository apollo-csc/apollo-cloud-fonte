# Alterações desta cópia em relação ao repositório interno

Versão: **33.0.11-apollo-1.1.5**. Esta cópia é gerada a partir do repositório interno do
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
