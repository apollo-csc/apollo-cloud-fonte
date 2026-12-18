# Testes do link do código-fonte (APOLLO-541)

O Apollo Cloud é Nextcloud (AGPL-3.0). A seção 13 da licença pede que quem usa
pela rede veja onde baixar o código. O `apollo_theme` mostra esse link em três
lugares, com o endereço gravado em `occ config:app:set apollo_theme source_url`
(o instalador grava a partir de `SOURCE_TAG` ou `SOURCE_URL`).

| Teste | O que confere | Como rodar |
|---|---|---|
| `fonte-url.php` | validador do endereço (só https, sem aspas/espaço/usuário), traduções pt_BR iguais no .js e no .json, versão do app | `php deploy/testes/apollo-541/fonte-url.php` |
| `instalador-fonte.sh` | `grava_link_fonte` do instalador (SOURCE_TAG, SOURCE_URL, recusa http, mantém o valor gravado) com Docker falso | `bash deploy/testes/apollo-541/instalador-fonte.sh` |
| `e2e-fonte.mjs` | num Nextcloud de teste com o app: link na entrada, em Informações pessoais e em Ajuda; e, sem endereço, nada aparece | ver o cabeçalho do arquivo (Node >= 22 + Chrome headless) |

Para o teste de ponta a ponta: habilite o `apollo_theme` num Nextcloud de teste,
grave um `source_url` e rode com `ESPERADO=com-link`; apague
(`occ config:app:delete apollo_theme source_url`) e rode com `ESPERADO=sem-link`.
