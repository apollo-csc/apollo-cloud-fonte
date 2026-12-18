# Apollo Cloud — gera o CSS da marca (apollo_theme/css/apollo.css): troca os
# Material Design Icons INLINE (bundles Vue do Nextcloud) pelos ícones Apollo
# via CSS mask + cores/login. Mecanismo: os wrappers Vue têm classe estável por
# ícone (.pencil-icon etc.); escondemos o desenho original (fill transparent) e
# pintamos currentColor através de um mask com o SVG (data URI).
# APLICAÇÃO: via app interno `apollo_theme` (custom_apps) — CSS estático,
# SEM config editável (white-label: o admin do contratante não altera).
import pathlib, re, urllib.parse

LIB = pathlib.Path(r"CAMINHO/DA/BIBLIOTECA/icones/svg")
# Saída = asset do app apollo_theme (CSS interno, servido estático — o
# theming_customcss foi aposentado; ver DECISOES "CSS interno"). Deploy:
#   docker cp apollo_theme/css/apollo.css <c>:/var/www/html/custom_apps/apollo_theme/css/apollo.css
#   + chown www-data + BUMP da <version> no appinfo/info.xml (é o cache-buster!)
#   + occ maintenance:repair? não — só redis FLUSHALL se ícone de tema mudou.
OUT = pathlib.Path(__file__).parent / "apollo_theme" / "css" / "apollo.css"

# O set novo (sistema-ui = estilo Lucide, de traço) usa outros nomes p/ alguns
# ícones que os mapas pedem. Alias: nome-pedido-pelo-mapa -> arquivo-no-set-novo.
# (Assim os mapas MDI/PATH/etc. ficam intactos; só o data_uri resolve o alias.)
ALIAS = {
    "attachment": "paperclip",
    "avatar-circle": "circle-user",
    "brackets-angle": "code",
    "bulletlist": "list",
    "chart": "chart-pie",
    "checkbox": "square",
    "checkbox-on": "square-check-big",
    "chevron-down-2": "chevrons-down",
    "close": "x",
    "grid-2x2-2": "grid-2x2",
    "human": "person-standing",
    "info-box": "info",
    "login": "log-in",
    "logout": "log-out",
    "message": "message-square",
    "message-text": "message-square-text",
    "minus-box": "square-minus",
    "note": "sticky-note",
    "plus-box": "square-plus",
    "reload": "refresh-cw",
    "settings-cog": "settings",
}

# classe MDI (sem o sufixo -icon) -> ícone da biblioteca Apollo
MDI_MAP = {
    "magnify": "search",
    "bell": "bell", "bell-outline": "bell", "bell-ring": "bell-ring",
    "pencil": "pencil", "pencil-outline": "pencil",
    "account": "user", "account-outline": "user",
    "account-circle": "avatar-circle", "account-circle-outline": "avatar-circle",
    "account-group": "users", "account-multiple": "users",
    "account-plus": "user-plus", "account-multiple-plus": "user-plus",
    "lock": "lock", "lock-outline": "lock",
    "lock-open": "unlock", "lock-open-outline": "unlock", "lock-open-variant": "unlock",
    "cellphone": "smartphone", "cellphone-link": "smartphone", "monitor": "monitor",
    "human": "human", "wheelchair-accessibility": "human",
    "clock": "clock", "clock-outline": "clock",
    "login": "login", "login-variant": "login",
    "logout": "logout", "logout-variant": "logout",
    "calendar": "calendar", "calendar-blank": "calendar",
    "upload": "upload", "tray-arrow-up": "upload", "download": "download",
    "folder": "folder", "folder-outline": "folder", "folder-plus": "folder-plus",
    "delete": "trash", "delete-outline": "trash", "trash-can": "trash", "trash-can-outline": "trash",
    "eye": "eye", "eye-outline": "eye", "eye-off": "eye-off", "eye-off-outline": "eye-off",
    "close": "close", "check": "check", "check-bold": "check",
    # caixas de seleção (NcCheckboxRadioSwitch): vazia / marcada / indeterminada
    "checkbox-blank-outline": "checkbox", "checkbox-blank": "checkbox",
    "checkbox-marked": "checkbox-on", "minus-box": "minus-box",
    "cog": "settings-cog", "cog-outline": "settings-cog",
    "share": "share", "share-variant": "share", "share-variant-outline": "share",
    "web": "earth", "earth": "earth",
    "information": "info-box", "information-outline": "info-box", "information-variant": "info-box",
    "help-circle": "book-open", "help-circle-outline": "book-open",
    "dots-horizontal": "more-horizontal", "dots-vertical": "more-vertical",
    "plus": "plus", "minus": "minus",
    "arrow-left": "arrow-left", "arrow-right": "arrow-right",
    "arrow-up": "arrow-up", "arrow-down": "arrow-down",
    "chevron-left": "chevron-left", "chevron-right": "chevron-right",
    "chevron-up": "chevron-up", "chevron-down": "chevron-down",
    "content-copy": "copy", "link": "link", "link-variant": "link",
    "open-in-new": "external-link", "send": "send", "refresh": "reload",
    "star": "star", "star-outline": "star", "heart": "heart", "heart-outline": "heart",
    # --- sidebar do Photos (mesma mecânica MDI-classe) ---
    "image": "image", "image-outline": "image",
    "camera": "camera", "camera-outline": "camera",
    "video": "video", "video-outline": "video",
    "image-multiple": "images", "image-multiple-outline": "images",
    "account-group": "users", "account-group-outline": "users",
    "account-box-multiple": "users", "account-box-multiple-outline": "users",
    "calendar-today": "calendar", "calendar-today-outline": "calendar",
    "tag": "bookmark", "tag-outline": "bookmark", "tag-multiple": "bookmark",
    "map-marker": "map-pin", "map-marker-outline": "map-pin",
    "map": "earth", "map-outline": "earth",
    # --- varredura preventiva jul/2026 (Files/Dashboard/Settings/Admin) ---
    "account-multiple-outline": "users",
    "arrow-u-left-top": "undo", "arrow-u-right-top": "redo",
    "chart-pie-outline": "chart", "chart-pie": "chart",
    "code-brackets": "brackets-angle",
    "emoticon-outline": "smile", "emoticon": "smile",
    "menu-open": "menu", "menu-up": "chevron-up", "menu-down": "chevron-down",
    "paperclip": "attachment",
    "plus-box-multiple-outline": "plus-box", "plus-box-multiple": "plus-box",
    "qrcode-scan": "scan-barcode", "qrcode": "scan-barcode",
    "tray-arrow-down": "download",
    "view-grid-outline": "grid-2x2-2", "view-grid": "grid-2x2-2",
    "format-header-1": "heading-1", "format-header1": "heading-1",
    "format-list-bulleted": "bulletlist",
    # NÃO mapeados de propósito: format-bold/italic/underline/strikethrough
    # (o set pixel não tem equivalentes de formatação) e loading (spinner
    # animado — virar mask estático perderia a animação).
    # --- Talk (spreed), jul/2026: chat + chamada de vídeo ---
    # A maioria dos botões do Talk é MDI-por-classe → entram aqui. Só mapeamos
    # os que têm equivalente pixel LIMPO (regra: não inventar).
    "microphone": "mic", "microphone-outline": "mic",
    "microphone-off": "mic-off", "microphone-off-outline": "mic-off",
    "phone": "phone", "phone-outline": "phone",
    "message": "message", "message-outline": "message",
    "message-text": "message-text", "message-text-outline": "message-text",
    "message-reply-text": "message-text", "forum": "message", "forum-outline": "message",
    "reply": "corner-up-left", "reply-outline": "corner-up-left",
    "at": "at-sign", "pound": "hash",
    "attachment": "attachment",
    "microphone-off-outline": "mic-off",
    "filter-outline": "filter", "filter": "filter",
    "chat-plus-outline": "message", "chat-plus": "message",
    "home-outline": "home", "home": "home",
    "calendar-blank-outline": "calendar",
    # tela de chat/chamada do Talk
    "chevron-double-down": "chevron-down-2",
    "dock-right": "dock", "dock-left": "dock",
    "network-strength2-alert": "signal", "network-strength-2-alert": "signal",
    # NÃO mapeados: video-off/camera-off (sem "off" no set — o estado já muda a
    # cor; um vídeo liso confundiria) e phone-hangup (idem, sem hangup pixel).
}

# containers sem wrapper MDI (svg cru): seletor -> ícone da biblioteca
CONTAINER_MAP = {
    ".unified-search-menu .button-vue__icon svg": "search",
    ".contactsmenu__trigger-icon svg": "contact",  # header: menu de contatos = cartão de perfil
}

# NcIconSvgWrapper (.icon-vue): svg cru SEM classe por ícone — casamos pela
# assinatura do desenho (prefixo do atributo d do path, paths do @mdi/js).
# Requer :has() (Chrome/Edge/Safari, Firefox 121+); sem suporte, fica o original.
PATH_MAP = {
    "M12,17C10.89,17 10,16.1": "lock",      # mdiLockOutline (cadeados de visibilidade)
    "M12,5A3.5,3.5 0 0,0 8.5,": "users",    # mdiAccountGroup (visibilidade / compart. c/ outros)
    "M9,3V4H4V6H5V19A2,2 0 0,": "trash",    # mdiDelete
    "M9.5,3A6.5,6.5 0 0,1 16,": "search",   # mdiMagnify (lupa)
    "M20,0H4V2H20V0M4,24H20V2": "contact",  # mdiContacts (header) = cartão de perfil
    "M15,14C12.3": "user-plus",             # mdiAccountPlus(-Outline) — botão compartilhar / add usuários
    # --- sidebar do Photos ---
    "M8.5,13.5L11,16.5L14.5,1": "image",     # Todas as mídias
    "M20,4H16.83L15,2H9L7.17,": "camera",    # Fotos
    "M15,8V16H5V8H15M16,6H4A1": "video",     # Vídeos
    "M21,17H7V3H21M21,1H7A2,2": "images",    # Álbuns
    "M20,18H4V8H20M20,6H12L10": "folder",    # Pastas / Todos os arquivos
    "M19 3H18V1H16V3H8V1H6V3H": "calendar",  # Neste dia
    "M18 16.08C17.24 16.08 16": "share",     # Compartilhado
    "M21.41 11.58L12.41 2.58A": "bookmark",  # Etiquetas (photos)
    "M12,6.5A2.5,2.5 0 0,1 14": "map-pin",   # Lugares
    # --- sidebar do Files ---
    "M12,4A4,4 0 0,1 16,8A4,4": "user",      # Arquivos pessoais
    "M13.5,8H12V13L16.28,15.5": "clock",     # Recentes
    "M12,15.39L8.24,17.66L9.2": "star",      # Favoritos
    "M15,4A4,4 0 0,0 11,8A4,4": "share",     # Compartilhamentos
    "M3.9,12C3.9,10.29 5.29,8": "link",      # Compartilhado por link
    "M14,2L20,8V20A2,2 0 0,1 ": "file",      # Solicitações de arquivo
    "M6.5 10C7.3 10 8 9.3 8 8": "bookmark",  # Etiquetas (files)
    "M22,4A2,2 0 0,1 24,6V16A": "folder",    # Árvore de pastas
    # --- chevron de recolher (aparece nas 3 sidebars) ---
    "M7.41,8.58L12,13.17L16.5": "chevron-down",   # mdiChevronDown (▼)
    # ⚠️ `M19,6.41L17.59,5L12,10.59…` é o mdiClose (o X), NÃO um chevron — estava
    # mapeado errado p/ chevron-down → o botão FECHAR (modais tipo "Autenticação
    # necessária") virava uma seta p/ baixo. Correto é `close` (= x do Lucide).
    "M19,6.41L17.59,5L12,10.5": "close",
}

# Regras ESCOPADAS por id/container estável: sobrepõem o MDI_MAP global SÓ
# naquele lugar (o id dá especificidade que vence a regra de classe). Usar
# quando um mesmo ícone MDI deve ficar diferente em um ponto específico.
SCOPED_MAP = {
    # app Contacts, item "Todos os contatos" do menu lateral (li#everyone):
    # o account-multiple (que global vira `users`) aqui vira bloco de notas.
    "#everyone .material-design-icon.account-multiple-icon > svg": "note",
}

def data_uri(name: str, fill: str = "#000") -> str:
    name = ALIAS.get(name, name)
    svg = (LIB / f"{name}.svg").read_text(encoding="utf-8")
    svg = re.sub(r"\s+", " ", svg).strip()
    # p/ mask só o alfa importa; garante desenho OPACO. O set novo (Lucide) é de
    # TRAÇO (fill="none" + stroke="currentColor") → precisa pintar o STROKE.
    # O set antigo era PREENCHIDO (fill) → mantemos as trocas de fill p/ retro-
    # compat. ⚠️ NÃO tocar fill="none": é o que mantém o ícone como linha (se
    # virasse preenchido, o desenho vira um borrão sólido).
    svg = (svg.replace('fill="currentColor"', f'fill="{fill}"')
              .replace('fill="black"', f'fill="{fill}"')
              .replace('stroke="currentColor"', f'stroke="{fill}"'))
    return "data:image/svg+xml," + urllib.parse.quote(svg, safe="")

def mask_rule(selector: str, lib_icon: str, inline: bool = False) -> str:
    # !important: o NC aplica mask próprio (fade linear-gradient) nos ícones
    # do header — sem !important a regra dele vence e o pixel nunca aparece.
    # O data URI vem de uma custom property (--ai-<icone>) definida 1x no topo,
    # p/ não repetir o mesmo SVG dezenas de vezes (arquivo ~4x menor).
    # inline=True: usa o data URI direto (sem var). Necessário nas regras
    # ESCOPADAS por id (#everyone): observado que, servidas via <link> do
    # theming_customcss, elas não enxergavam a custom property (var vinha
    # vazio → mask:none → a regra global vencia). Inline resolve sem depender
    # da cascata das --ai-*; o custo de tamanho é irrelevante (poucas regras).
    v = f'url("{data_uri(lib_icon)}")' if inline else f"var(--ai-{lib_icon})"
    return (
        f"{selector} {{\n"
        f"  -webkit-mask: {v} center / contain no-repeat !important;\n"
        f"  mask: {v} center / contain no-repeat !important;\n"
        f"  background-color: currentColor !important;\n"
        f"}}\n"
        f"{selector} path {{ fill: transparent !important; }}\n"
    )

css = ["""/* ============================================================================
   Apollo Cloud — iconografia pixel Apollo sobre os MDI inline (bundles Vue).
   GERADO por build-custom-icons-css.py — editar lá, não aqui.
   Wrappers .material-design-icon.<nome>-icon têm classe estável por ícone;
   o desenho original fica transparente e o mask pinta o pixel em currentColor.
   ============================================================================ */
"""]

# Dedup: cada ícone único vira UMA custom property (--ai-<nome>); as regras
# referenciam por var(). Dezenas de mapeamentos apontam p/ o mesmo SVG, então
# isso encolhe MUITO o arquivo (evita repetir data URIs) — cabe no limite de
# arg do `occ config:app:set` de novo.
_used = sorted(set(MDI_MAP.values()) | set(CONTAINER_MAP.values())
               | set(PATH_MAP.values()) | set(SCOPED_MAP.values()) | {"notebook"})
css.append(":root,\n:host {\n"
           + "".join(f'  --ai-{n}: url("{data_uri(n)}");\n' for n in _used)
           + "}\n")

for mdi, lib in MDI_MAP.items():
    css.append(mask_rule(f".material-design-icon.{mdi}-icon > svg", lib))
for sel, lib in CONTAINER_MAP.items():
    css.append(mask_rule(sel, lib))
for prefix, lib in PATH_MAP.items():
    # descendente (.icon-vue svg): algumas telas (Files) põem um <span> extra
    # entre .icon-vue e o <svg> — filho-direto (>) não casava lá.
    css.append(mask_rule(f'.icon-vue svg:has(> path[d^="{prefix}"])', lib))
for sel, lib in SCOPED_MAP.items():
    css.append(mask_rule(sel, lib, inline=True))

# Favoritos (Talk): a estrela sobreposta ao avatar (.overlap-icon) é nativamente
# AMARELA e PREENCHIDA (o svg vem com fill #FFCC00) — a regra global star→Lucide
# (traço, currentColor) a deixava em linhas brancas. Pedido da direção: voltar
# a ser amarela e cheia, mas com a NOSSA estrela: mask = star do set com o path
# PREENCHIDO (path é fechado → trocar fill="none" por fill funciona; NÃO fazer
# isso em ícone aberto) + background #FFCC00 (o amarelo nativo do NC). Escopo
# .overlap-icon = só o marcador de favorito sobre avatares; as outras estrelas
# (traço, currentColor) ficam como estão. URI inline (regra escopada — var()
# não é confiável aqui, ver nota do SCOPED_MAP).
_star = re.sub(r"\s+", " ", (LIB / "star.svg").read_text(encoding="utf-8")).strip()
_star = (_star.replace('fill="none"', 'fill="#000"')
              .replace('stroke="currentColor"', 'stroke="#000"'))
_star_uri = "data:image/svg+xml," + urllib.parse.quote(_star, safe="")
_fav = ".overlap-icon .material-design-icon.star-icon > svg"
css.append(
    f"{_fav} {{\n"
    f'  -webkit-mask: url("{_star_uri}") center / contain no-repeat !important;\n'
    f'  mask: url("{_star_uri}") center / contain no-repeat !important;\n'
    f"  background-color: #FFCC00 !important;\n"
    f"}}\n"
    f"{_fav} path {{ fill: transparent !important; }}\n"
)

# indicador nativo do <input type=date>: não é DOM, é pseudo-elemento do Chrome
css.append(
    'input[type="date"]::-webkit-calendar-picker-indicator,\n'
    'input[type="datetime-local"]::-webkit-calendar-picker-indicator {\n'
    f'  background: url("{data_uri("calendar", "#eff8f3")}") center / contain no-repeat !important;\n'
    "  filter: none !important;\n"
    "}\n"
)

# Activity: o item "Contatos" (/apps/activity/contacts) compartilha o arquivo
# contacts.svg com "Por outros" — ficava 2-pessoas (users). Havia um truque de
# mascarar esse <img> com a agenda; funcionava com o set PREENCHIDO (a silhueta
# cheia clipava o bitmap num blob de agenda). Com o set novo (Lucide, TRAÇO) a
# máscara é fina e clipar o bitmap users vira fragmentos → REMOVIDO. O item fica
# com `users` (Lucide), consistente. A identidade "agenda" p/ contatos mora no
# lugar certo: menu lateral do app Contacts (SCOPED_MAP #everyone → sticky-note).

# Talk (spreed): mentions/reminders/meetings do dashboard já são as versões
# Apollo (renders emerald 600x600 em custom_apps/spreed/img/dashboard/, fonte
# versionada em brand/talk-cards-apollo/). Só o welcome.png segue sendo o PNG
# azul do fornecedor → continua escondido até chegar a versão Apollo dele.
css.append('img[src*="/spreed/img/dashboard/welcome"] { display: none !important; }\n')

# ---- Tema claro: FORÇAR o mesmo verde #2FE68C do dark ----
# (jul/2026) A direção quer o accent IDÊNTICO nos dois temas. Só remover o
# override do #00783D NÃO bastou: o NC, no tema claro, ESCURECE sozinho o
# --color-primary-element (contraste sobre branco) → o verde ficava diferente.
# Então forçamos o bright #2FE68C (+ texto grafite sobre ele) nos 3 estados de
# "claro ativo", espelhando o dark. Trade-off de contraste aceito (marca manda).
LIGHT_VARS = (
    "  --color-primary: #2FE68C;\n"
    "  --color-primary-element: #2FE68C;\n"
    "  --color-primary-element-hover: #29d07e;\n"
    "  --color-primary-element-text: #141414;\n"
    "  --color-primary-element-text-dark: #141414;\n"
    "  --color-primary-text: #141414;\n"
)
css.append(
    "body[data-theme-light],\n"
    "body[data-theme-light-highcontrast] {\n" + LIGHT_VARS + "}\n"
    "@media (prefers-color-scheme: light) {\n"
    "  body[data-theme-default] {\n" + LIGHT_VARS.replace("  ", "    ") + "  }\n"
    "}\n"
)

# ---- Fundo: escurecer + desfocar (imagem = pano de fundo, não protagonista) ----
# O NC pinta a imagem DIRETO no `body` (core/css/server.css):
#   body { background-image: var(--image-background); background-size: cover;
#          background-position: center; position: fixed }
# Como está no próprio body, não dá p/ desfocar SÓ o fundo sem borrar o conteúdo.
# Solução: repintar a MESMA imagem (mesma custom property `--image-background`,
# sem novo asset) num pseudo-elemento FIXO atrás de tudo — z-index:-1 fica ACIMA
# do background do body e ABAIXO do conteúdo/#header — aplicar blur nele e
# sobrepor um gradiente escuro, MAIS FORTE NO TOPO, onde o #header (transparente,
# texto branco var(--color-background-plain-text)) mora: melhora a legibilidade
# da barra e tira a imagem do "destaque".
#   • inset negativo (-40px) > raio do blur (10px): esconde a franja transparente
#     que o blur cria nas bordas (senão o bg NÍTIDO do body vazaria por baixo).
#   • os stops do gradiente contam a partir do topo do pseudo (40px ACIMA da
#     viewport), por isso o fim da zona forte = calc(40px + --header-height) cai
#     exatamente na base do #header.
#   • tinta = emerald quase-preto, alinhada a --color-background-plain (#093315),
#     p/ manter a marca (não vira preto puro). Vale p/ login E telas logadas
#     (a regra do body é global no core), mantendo o fundo coeso.
css.append(
    "body::before {\n"
    '  content: "";\n'
    "  position: fixed;\n"
    "  inset: -40px;\n"
    "  z-index: -1;\n"
    "  pointer-events: none;\n"
    "  background-image:\n"
    "    linear-gradient(to bottom,\n"
    "      rgba(4, 15, 9, 0.88) 0,\n"
    "      rgba(4, 15, 9, 0.80) calc(40px + var(--header-height, 50px)),\n"
    "      rgba(4, 15, 9, 0.52) 380px,\n"
    "      rgba(4, 15, 9, 0.50) 100%),\n"
    "    var(--image-background);\n"
    "  background-size: cover, cover;\n"
    "  background-position: center, center;\n"
    "  background-repeat: no-repeat, no-repeat;\n"
    "  filter: blur(10px);\n"
    "}\n"
)

# ---- Tela de LOGIN: mesmo fundo do interno (via isolation) + assinatura de marca ----
# O login deve ficar IDÊNTICO ao fundo das telas logadas — MESMA regra base
# `body::before` (blur 10px, gradiente 0.88→0.50). NÃO reforçar (blur 16px/piso
# 0.80 ficou pesado demais). O login só precisa do `isolation` abaixo p/ o efeito
# APARECER (bug de ordem de pintura — ver comentário na regra). Sem override de
# `::before` no login: ele herda a regra base tal e qual o interno.
# Fontes de marca servidas como asset público do tema (/themes/... = 200 sem
# login) — VT323 tem 150 KB, embutir em base64 incharia o CSS; servir arquivo é
# mais leve. O título e o botão ganham o glow LED emerald (assinatura da marca,
# mesmo padrão do autentikey).
css.append(
    "@font-face {\n"
    '  font-family: "VT323";\n'
    '  src: url("/themes/apollo/core/fonts/VT323-Regular.ttf") format("truetype");\n'
    "  font-display: swap;\n"
    "}\n"
    # ⚠️ CORREÇÃO DE STACKING (essencial p/ o login): no login o <html> tem
    # background PRÓPRIO (rgb(9,51,21)) → a imagem do <body> NÃO propaga p/ o
    # canvas, é pintada na caixa do body (fluxo normal). Aí um `body::before`
    # z-index:-1 é pintado ANTES do bg do body → a imagem NÍTIDA cobre o overlay
    # e o blur/escurecimento somem (bug: fundo "destacado" no login, mesmo com o
    # computed style certo). Fix: tornar #body-login um STACKING CONTEXT
    # (isolation:isolate) → o ::before(z-1) passa a ser pintado DENTRO do body,
    # na FRENTE do seu background, mas ainda ATRÁS do card. (Nas telas logadas
    # não era preciso: lá a UI opaca cobre o fundo.)
    "#body-login {\n"
    "  isolation: isolate;\n"
    "}\n"
    # Logo do login = DESTAQUE (invertido do título): lockup VERDE (sem fundo) +
    # glow LED emerald via drop-shadow encadeado (segue o contorno das letras/
    # nuvem — por isso a versão SEM fundo, não a -fundo-preto).
    "#body-login #header .logo {\n"
    '  background-image: url("/themes/apollo/core/img/cloud-lockup-verde.svg") !important;\n'
    "  filter:\n"
    "    drop-shadow(0 0 2px rgba(47, 230, 140, 0.9))\n"
    "    drop-shadow(0 0 8px rgba(47, 230, 140, 0.7))\n"
    "    drop-shadow(0 0 20px rgba(47, 230, 140, 0.45)) !important;\n"
    "}\n"
    # Título = letra NORMAL (system-ui, como o NC original) + texto trocado p/
    # "Entre em Apollo Cloud". Sem VT323/cor/glow — o destaque foi p/ a logo.
    # Troca via ::after: `content:"string"` funciona no customcss (só `content:
    # url()` é descartado quando servido por <link>). font-size:0 colapsa o texto
    # nativo do <h2>; o ::after o substitui em 22.5px ABSOLUTO (o rem do NC é 15px,
    # não 16 → rem daria tamanho errado). Os demais atributos (family/cor/align)
    # herdam do <h2> nativo = "igual era antes".
    # ⚠️ line-height explícito: `font-size:0` zera TAMBÉM o line-height herdado →
    # a caixa do <h2> colapsa (9px em vez de 21px) e o texto do ::after transborda
    # p/ CIMA, comendo a margem superior do card (topo parecia menor que a base).
    # Restaurar 21px (o line-height nativo do headline) devolve a altura e centra.
    "#body-login .login-form__headline {\n"
    "  font-size: 0 !important;\n"
    "  line-height: 21px !important;\n"
    # margin-bottom nativo do headline é 12px → gap título→1ª caixa ficava 26px
    # (vs 14px entre as caixas). Zerar iguala o gap ao das caixas (14px).
    "  margin-bottom: 0 !important;\n"
    "}\n"
    "#body-login .login-form__headline::after {\n"
    '  content: "Entre em Apollo Cloud";\n'
    "  font-size: 22.5px;\n"
    "  line-height: 21px;\n"
    "  font-weight: 700;\n"
    "}\n"
    "#body-login .button-vue--vue-primary {\n"
    "  box-shadow:\n"
    "    0 0 12px rgba(47, 230, 140, 0.5),\n"
    "    0 0 28px rgba(47, 230, 140, 0.28) !important;\n"
    "}\n"
    "#body-login .button-vue--vue-primary:hover {\n"
    "  box-shadow:\n"
    "    0 0 16px rgba(47, 230, 140, 0.65),\n"
    "    0 0 36px rgba(47, 230, 140, 0.38) !important;\n"
    "}\n"
    # Campos (NcTextField): o label nativo FLUTUA p/ cima da borda no `:focus`,
    # criando uma "moldura" que corta o anel do input (parecia quebrado). direção
    # quis PLACEHOLDER puro: o título fica DENTRO da caixa (posição de repouso,
    # top 6.5px) e some ao digitar. (1) travamos o label na posição de repouso
    # mesmo no `:focus` (sem subir, sem fundo/moldura); (2) escondemos quando o
    # campo tem valor — `:not(:placeholder-shown)` casa "tem texto" (o input tem
    # placeholder="" nativo). O label é irmão SEGUINTE do input no DOM (`~`).
    # A caixa vazia fica idêntica ao nativo (direção: "está bonita, não alterar").
    "#body-login .input-field__label {\n"
    "  top: 6.5px !important;\n"
    "  transform: none !important;\n"
    "  font-size: 12px !important;\n"
    "  background: transparent !important;\n"
    "  border: none !important;\n"
    "  border-radius: 0 !important;\n"
    "  transition: opacity .12s ease !important;\n"
    "}\n"
    "#body-login .input-field__input:focus ~ .input-field__label {\n"
    "  top: 6.5px !important;\n"
    "  transform: none !important;\n"
    "  font-size: 12px !important;\n"
    "}\n"
    "#body-login .input-field__input:not(:placeholder-shown) ~ .input-field__label {\n"
    "  opacity: 0 !important;\n"
    "}\n"
)

# ---- Header das telas LOGADAS: ícones da ESQUERDA (app-menu) iguais aos da DIREITA ----
# Comportamento nativo do NcAppMenu (confirmado no CSSOM do NC 33):
#   • `.app-menu-entry__label` = opacity:0; no :hover/:focus-within (do item OU da
#     lista `.app-menu__list`) vira opacity:1 e o ícone SOBE (`margin-block-end:
#     1lh`) → é o "nome ao passar o mouse".
#   • `.app-menu-icon__icon` recebe `mask: var(--header-menu-icon-mask)` — gradiente
#     que FADE a metade de baixo (opaco 25% → 55% transparente 90%): É A "SOMBRA NA
#     PARTE DE BAIXO" (não é text/box/drop-shadow — conferido). Só os ícones da
#     ESQUERDA têm; os da direita (botões) não. Removê-la iguala à direita.
#   • Botões da DIREITA: opacity 0.85 no repouso → 1 no hover = o "brilho branco".
# Objetivo ("deixar a esquerda IGUAL à direita"): (1) sem nome no hover + ícone não
# sobe; (2) SEM a máscara de fade; (3) mesmo brilho: opacity 0.85 → 1 no hover.
# (O indicador de ativo `--active::before` fica removido — a direita não tem nada
#  embaixo; mantém a paridade.)
css.append(
    "#header .app-menu-entry__label,\n"
    "#header .app-menu-entry:hover .app-menu-entry__label,\n"
    "#header .app-menu-entry:focus-within .app-menu-entry__label,\n"
    "#header .app-menu__list:hover .app-menu-entry__label,\n"
    "#header .app-menu__list:focus-within .app-menu-entry__label {\n"
    "  opacity: 0 !important;\n"
    "}\n"
    "#header .app-menu-entry:hover .app-menu-entry__icon,\n"
    "#header .app-menu-entry:focus-within .app-menu-entry__icon,\n"
    "#header .app-menu__list:hover .app-menu-entry__icon,\n"
    "#header .app-menu__list:focus-within .app-menu-entry__icon {\n"
    "  margin-block-end: 0 !important;\n"
    "}\n"
    "#header .app-menu-entry--active::before {\n"
    "  display: none !important;\n"
    "}\n"
    # (2) remove a máscara de fade (a "sombra") + (3) opacity igual à direita
    "#header .app-menu-icon__icon {\n"
    "  -webkit-mask: none !important;\n"
    "  mask: none !important;\n"
    "  opacity: 0.85 !important;\n"
    "  transition: opacity 0.1s ease-in-out !important;\n"
    "}\n"
    "#header .app-menu-entry:hover .app-menu-icon__icon,\n"
    "#header .app-menu-entry:focus-within .app-menu-icon__icon {\n"
    "  opacity: 1 !important;\n"
    "}\n"
)

# ---- Flow (workflowengine): card da operação em cor de marca, não azul ----
# Cada operação de fluxo tem um card colorido (`.actions__item.colored`) cuja cor
# vem do `getColor()` da operação (WriteToConversation/Talk = azul #0082c9, via
# custom property inline de nome hasheado pelo Vue scoped — não confiável). O azul
# destoa do verde da marca. Sobrescrevemos o `background-color` direto p/ o verde
# ACCENT #2FE68C (o "nosso verde"). O NC calcula o texto como preto (#000) sobre a
# cor da operação → preto sobre o verde claro tem ótimo contraste; o botão interno
# é escuro c/ texto verde-claro (destaca). (Antes usei #00783D escuro — a direção
# apontou que não é o nosso verde.)
css.append(
    ".actions__item.colored {\n"
    "  background-color: #2FE68C !important;\n"
    "}\n"
)

# ---- Acessibilidade: remover a opção "Fonte para dislexia" (OpenDyslexic) ----
# A direção pediu p/ desabilitar essa fonte. A opção é o card
# `.theming__preview--opendyslexic` na tela "Aparência e acessibilidade" — escondê-lo
# tira a opção da UI (ninguém ativa). (Os outros previews de tema seguem intactos.)
css.append(
    ".theming__preview--opendyslexic {\n"
    "  display: none !important;\n"
    "}\n"
)

# ---- Rodapé de "Informações pessoais" (.development-notice): white-label ----
# O NC põe 3 <p>: [1] "Motivos para usar o Nextcloud" (marketing), [2] "Desenvolvido
# pela comunidade Nextcloud. O código-fonte é licenciado sob a AGPL." (atribuição +
# disclosure), [3] botões de rede social (marketing). A direção pediu trocar o [2]
# p/ Apollo. ⚠️ AGPL §13: o disclosure do código-fonte é OBRIGATÓRIO ao servir pela
# rede (ver topo deste DECISOES) — por isso NÃO apagamos a menção à licença, só
# rebrandizamos: "Apollo Cloud — código-fonte sob AGPL". (Em produção, readicionar
# o LINK clicável p/ o repo Apollo — pendência já registrada.) font-size:0 colapsa
# o texto nativo; o ::after o substitui (content string funciona via <link>).
css.append(
    ".development-notice > p:nth-of-type(2) {\n"
    "  font-size: 0 !important;\n"
    "}\n"
    '.development-notice > p:nth-of-type(2)::after {\n'
    '  content: "Apollo Cloud — código-fonte sob AGPL";\n'
    "  font-size: 15px;\n"
    "}\n"
    # p3 = botões de rede social (compartilhar o Nextcloud) → removidos (white-label).
    ".development-notice .social-button {\n"
    "  display: none !important;\n"
    "}\n"
    # p1 = botão "Motivos para usar o Nextcloud na sua empresa" → rebrand p/ Apollo.
    # O ícone (.icon-file-text, 20x20 via background) NÃO depende de font-size, e o
    # espaçamento é `gap:8px` (flex) → font-size:0 colapsa só o texto; o ::after o
    # substitui, ícone e alinhamento intactos. (O PDF de destino segue sendo o do
    # fornecedor — trocar exige gerar um material Apollo; fora do escopo deste CSS.)
    "#open-reasons-use-nextcloud-pdf {\n"
    "  font-size: 0 !important;\n"
    "}\n"
    "#open-reasons-use-nextcloud-pdf::after {\n"
    '  content: "Motivos para usar Apollo Cloud na sua empresa.";\n'
    "  font-size: 15px;\n"
    "}\n"
)

# ---- Tela "Privacidade" (app privacy): white-label do Manifesto de Dados ----
# A seção "Manifesto de Dados do Usuário 2.0" renderiza 3 colunas
# (.manifesto__section): Controle / Conhecimento / "Liberdade para escolher uma
# plataforma". A 3ª fala de sair do fornecedor ("sem bloqueio do fornecedor") e o
# link "Saiba mais ↗" (a.manifesto__link) aponta p/ nextcloud.com/yourdata —
# marketing do fornecedor, fora num white-label. A direção pediu p/ remover ambos.
# (O texto "Na Nextcloud…" da seção "Sua conta" NÃO é CSS: é l10n do app privacy —
# ver deploy/patch-privacy-l10n.sh.)
css.append(
    ".manifesto .manifesto__container .manifesto__section:last-child {\n"
    "  display: none !important;\n"
    "}\n"
    ".manifesto a.manifesto__link {\n"
    "  display: none !important;\n"
    "}\n"
)

# ---- Tela "Ajuda & privacidade" (/settings/help): botões on-brand + rebrand ----
# Os 4 botões de documentação (`.help-content .button`) vinham verde-escuro (#192B22)
# com texto verde-claro. A direção quer o ACCENT #2FE68C de fundo, texto E ícone
# PRETOS. Escopo `.help-content` p/ NÃO afetar os `.button` do resto do NC.
# ⚠️ A seta ↗ (U+2197) é NÓ DE TEXTO e no Windows renderiza como EMOJI azul (ignora
# `color`) → "setas azuis". Não dá p/ trocar um caractere no meio do texto só com
# CSS → o JS `js/apollo-external.mjs` (carregado pelo listener) remove o ↗ e põe um
# `<span class="apollo-ext-icon">`; o CSS abaixo o pinta com o external-link do
# nosso set (mask, preto). Assim a seta vira o NOSSO SVG, preto.
# Título `.help-content__heading` = "…do Nextcloud" → "…do Apollo Cloud".
css.append(
    ".help-content .button {\n"
    "  background-color: #2FE68C !important;\n"
    "  border-color: #2FE68C !important;\n"
    "  color: #000000 !important;\n"
    "}\n"
    ".help-content .button:hover,\n"
    ".help-content .button:focus-visible {\n"
    "  background-color: #29d07e !important;\n"
    "  border-color: #29d07e !important;\n"
    "  color: #000000 !important;\n"
    "}\n"
    ".help-content .button .apollo-ext-icon {\n"
    "  display: inline-block;\n"
    "  width: 1em;\n"
    "  height: 1em;\n"
    "  vertical-align: -0.125em;\n"
    "  margin-inline-start: 5px;\n"
    "  background-color: #000000 !important;\n"
    "  -webkit-mask: var(--ai-external-link) center / contain no-repeat;\n"
    "  mask: var(--ai-external-link) center / contain no-repeat;\n"
    "}\n"
    ".help-content__heading {\n"
    "  font-size: 0 !important;\n"
    "  line-height: 40.5px !important;\n"
    "}\n"
    ".help-content__heading::after {\n"
    '  content: "Ajuda & recursos de privacidade do Apollo Cloud";\n'
    "  font-size: 27px;\n"
    "}\n"
)

OUT.write_text("\n".join(css), encoding="utf-8")
print(f"ok: {OUT} ({len(MDI_MAP)} MDI + {len(CONTAINER_MAP)} containers + {len(PATH_MAP)} paths, {OUT.stat().st_size // 1024} KB)")
