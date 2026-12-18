# gera os SVGs (traço, recoloridos) do tema Apollo p/ o header do Nextcloud
# origem: biblioteca Apollo (set novo sistema-ui = Lucide) · destino:
# apps/cloud/deploy/theme-apollo/ (fonte versionada). Servidos como <img>.
import pathlib, re

LIB = pathlib.Path(r"CAMINHO/DA/BIBLIOTECA/icones/svg")
DST = pathlib.Path(r"CAMINHO/DO/REPOSITORIO/deploy/theme-apollo")

# set novo (Lucide) usa outros nomes p/ alguns ícones. Alias: nome-pedido -> arquivo.
ALIAS = {
    "message": "message-square", "human": "person-standing", "settings-cog": "settings",
    "info-box": "info", "logout": "log-out", "reload": "refresh-cw",
    "algorithm": "workflow", "comment": "message-circle",
}

# lib icon -> caminho que o Nextcloud busca dentro do tema
# header app-menu: autorados BRANCOS (exibidos sem filtro)
MAP = {
    "grid-3x2": "apps/dashboard/img/dashboard.svg",
    "folder":   "apps/files/img/app.svg",
    "image":    "apps/photos/img/photos.svg",
    "zap":      "apps/activity/img/activity.svg",
    # --- apps de colaboração instalados em jul/2026 (header/app-menu) ---
    "message":   "apps/spreed/img/app.svg",         # Talk (chat + vídeo)
    "calendar":  "apps/calendar/img/calendar.svg",  # Calendar (nav usa calendar.svg)
    "contact":   "apps/contacts/img/app.svg",       # Contacts (agenda de contatos)
    "file-text": "apps/richdocuments/img/app.svg",  # Office (editor de documentos)
}

# menu da conta / settings / sidebars: autorados PRETOS (o NC aplica filter no dark)
BLACK_MAP = {
    "human":        ["apps/theming/img/accessibility-dark.svg", "apps/theming/img/accessibility.svg"],
    "settings-cog": ["apps/settings/img/admin.svg"],
    "user":         ["apps/settings/img/personal.svg", "core/img/actions/user.svg"],
    "blocks":       ["apps/settings/img/apps.svg"],
    "book-open":    ["apps/settings/img/help.svg"],
    "info-box":     ["apps/firstrunwizard/img/info.svg"],
    "logout":       ["core/img/actions/logout.svg"],
    "smartphone":   ["core/img/clients/phone.svg"],
    "algorithm":    ["apps/workflowengine/img/app-dark.svg"],
    "shield":       ["apps/privacy/img/app-dark.svg"],
    # sidebar do Activity + configurações (todas <img>): ícone semelhante Apollo
    "lock":         ["apps/settings/img/password.svg", "core/img/actions/password.svg"],
    "bell":         ["apps/notifications/img/notifications-dark.svg", "apps/notifications/img/notifications.svg"],
    "share":        ["core/img/actions/share.svg"],
    "clock":        ["apps/dav/img/schedule.svg"],
    "zap":          ["apps/activity/img/activity-dark.svg"],
    # contacts.svg é compartilhado por "Por outros" E "Contatos" (Activity) —
    # fica 2-pessoas (como antes). Só o item "Contatos" vira agenda, via regra
    # por href no custom-icons.css (não dá p/ diferenciar pelo arquivo).
    "users":        ["apps/settings/img/users.svg", "apps/circles/img/circles-dark.svg", "core/img/places/contacts.svg"],
    "reload":       ["apps/files/img/change.svg"],
    "folder":       ["apps/theming/img/core/filetypes/folder.svg", "core/img/places/files.svg"],
    "check":        ["core/img/actions/checkmark.svg"],
    "comment":      ["core/img/actions/comment.svg"],
    "star":         ["core/img/actions/star-dark.svg"],
    "calendar":     ["core/img/places/calendar.svg"],
}

def recolor(svg: str, color: str) -> str:
    # Lucide é de TRAÇO (fill="none" + stroke="currentColor") → pinta o STROKE.
    # Retrocompat com set preenchido → também troca fill. ⚠️ NÃO forçar fill na
    # raiz de um ícone de traço (encheria o desenho): só força se, após as
    # trocas, NENHUM fill/stroke ficou colorido (ícone sem currentColor algum).
    svg = svg.replace('fill="currentColor"', f'fill="{color}"')
    svg = svg.replace('fill="black"', f'fill="{color}"')
    svg = svg.replace('stroke="currentColor"', f'stroke="{color}"')
    if f'"{color}"' not in svg:
        svg = re.sub(r"<svg ", f'<svg fill="{color}" ', svg, count=1)
    return svg

def load(name: str) -> str:
    return (LIB / f"{ALIAS.get(name, name)}.svg").read_text(encoding="utf-8")

for name, rel in MAP.items():
    out = DST / rel
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(recolor(load(name), "#ffffff"), encoding="utf-8")
    print(f"{name}.svg -> {rel} (branco)")

for name, rels in BLACK_MAP.items():
    src = load(name)
    for rel in rels:
        out = DST / rel
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(recolor(src, "#000000"), encoding="utf-8")
        print(f"{name}.svg -> {rel} (preto/invert)")
print("ok")
