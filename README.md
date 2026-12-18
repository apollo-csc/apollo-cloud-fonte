# Apollo Cloud — código-fonte (AGPL-3.0)

Este repositório traz o código-fonte das modificações que o **Apollo Cloud**
faz sobre o **Nextcloud Server**, oferecido em cumprimento à licença
GNU Affero General Public License, versão 3 (AGPL-3.0), em especial a seção 13
(uso pela rede). Versão desta cópia: **33.0.11-apollo-1.0.40**.

## Base

- Nextcloud Server **33.0.11**, sem alterações além das descritas aqui:
  <https://github.com/nextcloud/server/tree/v33.0.11>
- Imagem Docker oficial do Nextcloud (`nextcloud:<versão>-apache`).
- Os scripts desta cópia são de quando o repositório fixava o Nextcloud 33.0.6; ver
  `ALTERACOES-DO-ESPELHO.md` ("Origem desta versão").
- Apps do Nextcloud instalados pela loja nas versões fixadas em `deploy/install-apollo-cloud.sh` (`APP_VER`).

## O que há aqui

| Caminho | O que é |
|---|---|
| `deploy/apollo_theme/` | app Nextcloud com a identidade visual Apollo (CSS, JS, ajuste de zoom do visualizador, modelo de e-mail) |
| `deploy/theme-apollo/` | tema (`themes/apollo`) com ícones e imagens |
| `deploy/install-apollo-cloud.sh` | instalador: aplica apps, configuração, tema e patches sobre um Nextcloud limpo |
| `deploy/aplicar-tema-apollo.sh`, `deploy/aplicar-login-apollo.sh` | aplicam o tema e a tela de entrada numa instância |
| `deploy/patch-*.php`, `deploy/patch-*.sh` | alterações em arquivos do Nextcloud (lista abaixo) |
| `deploy/*.py`, `deploy/make-ico.php` | geradores de CSS e ícones |
| `brand/` | logos e imagens da marca usados pelo instalador |

### Arquivos do Nextcloud alterados pelos patches

- `apps/theming/lib/IconBuilder.php`, `apps/theming/lib/Controller/ThemingController.php` (`patch-theming-branding.php`)
- `lib/private/Mail/EMailTemplate.php` (`patch-mail-darkmode.php`)
- arquivos do app Talk (`spreed`) ligados à conversa "Nota para mim" (`patch-spreed-*.php`)
- traduções pt_BR de `privacy`, `settings`, `notifications` e `richdocuments` (`patch-privacy-l10n.sh`, `patch-brand-l10n.sh`)
- `core/img/manifest.json` e ícones do PWA (`apply-pwa-branding.sh`, `apollo-manifest.json`)

## Como montar

Sobre um Nextcloud 33.0.11 limpo em Docker, de dentro de `deploy/`:

```sh
MODE=lab CONTAINER=<container> ./install-apollo-cloud.sh
```

Variáveis e fases estão comentadas no início do script.

## O que não está aqui

- **Fontes JetBrains Mono e VT323** (licença SIL Open Font License 1.1, de
  terceiros): o CSS as procura em `themes/apollo/core/fonts/`. Baixe dos projetos
  de origem; sem elas, o navegador usa uma fonte monoespaçada do sistema.
- Configuração de servidores, senhas, chaves e dados de clientes (não fazem parte do
  código-fonte). Os endereços de exemplo foram trocados por `exemplo.com.br`;
  ver `ALTERACOES-DO-ESPELHO.md`.

## Licença

Código: **AGPL-3.0** (texto completo em `COPYING`), a mesma do Nextcloud.

Nextcloud Server: Copyright (c) Nextcloud GmbH e colaboradores, AGPL-3.0.

Modificações: Copyright (c) 2026 Apollo Solution. Esta versão (33.0.11-apollo-1.0.40) foi
modificada em 18/11/2026; a lista do que foi alterado está acima e em
`ALTERACOES-DO-ESPELHO.md`.

Nextcloud é marca da Nextcloud GmbH. "Apollo Cloud" e os logos em `brand/` e
`deploy/theme-apollo/` são marcas da Apollo Solution; a licença do código não dá
direito de uso das marcas.
