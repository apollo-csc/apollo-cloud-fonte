<?php
// PATCHES APOLLO no app theming do Nextcloud — PWA/ícones 100% marca Apollo Cloud.
// Substitui o antigo patch-pwa-icon-bg.php (patch 1 incluído aqui).
//
// Por quê: o NC gera UM PWA POR APP (manifest/<app> com nome "Arquivos - …",
// start_url do app e ícone do app) e compõe os ícones de app sobre a COR
// PRIMÁRIA. Num white-label deve existir UM único app (Apollo Cloud, nuvem,
// fundo preto) — não há config p/ isso, então 3 patches cirúrgicos:
//   1. IconBuilder::renderAppIcon — fundo do ícone: cor primária -> #141414
//   2. IconBuilder::renderAppIcon — desenho: ícone do app -> SEMPRE a logo (core)
//   3. ThemingController::getManifest — manifest de QUALQUER app -> o do core
//      (start_url raiz, ícones core => 1 PWA só)
//   4. ThemingController::getManifest — identidade do PWA: nome fixo
//      "Apollo Cloud" + theme/background #ffffff (o NC usa a cor PRIMÁRIA =>
//      splash/barra azuis; a marca nova é fundo branco)
//   5. IconBuilder::getTouchIcon — serve o PNG CRU do ícone (desde 17/nov/2026
//      o quadrado céu com C, full-bleed), sem o compositor (que adiciona quadrado #141414 + padding).
//      Pedido da direção 13/jul: nuvem sem fundo e sem margens. Torna os
//      patches 1-2 irrelevantes p/ o touch icon (ficam p/ outros usos do
//      renderAppIcon, ex.: favicon sem .ico enviado).
//
// ⚠️ /apps/theming é sobrescrito em UPGRADE do NC → REAPLICAR:
//   docker cp patch-theming-branding.php <c>:/tmp/ \
//   && docker exec -u www-data <c> php /tmp/patch-theming-branding.php
//   depois: apagar touchIcon-*/favIcon-* do appdata, bump do cachebuster
//   do theming e redis-cli FLUSHALL.
// Idempotente: cada patch detecta se já foi aplicado. Aborta se o código do NC
// mudou (0 ou >1 matches) — aí revisar manualmente.

$patches = [
    [
        'file'    => '/var/www/html/apps/theming/lib/IconBuilder.php',
        'search'  => 'style="fill:\' . $color . \';"',
        'replace' => 'style="fill:#141414;"',
        'desc'    => '1) fundo do icone de app -> #141414',
    ],
    [
        'file'    => '/var/www/html/apps/theming/lib/IconBuilder.php',
        // v2 (12/jul): getAppIcon('core') resolvia p/ o slot LOGO do theming =
        // lockup horizontal COM TEXTO -> recortado no quadrado virava "ApolloCl".
        // v3 (13/jul): cloud-icone-verde-512.png era a NUVEM PIXELADA ANTIGA
        // (brand arquivada) -> PWA instalava com o ícone velho. Passou a usar
        // cloud-pwa-512.png = nuvem lisa/gradiente (mesma arte do manifest
        // estático do login => 1 identidade visual).
        // v4 (22/jul): marca nova (nuvem em CAMADAS) -> apollocloud-pwa-512.png.
        // 'search' aceita alternativas: original do NC OU as linhas v1/v2/v3.
        'search'  => [
            '$appIcon = $this->util->getAppIcon($app);',
            '$appIcon = $this->util->getAppIcon(\'core\'); // APOLLO: sempre a logo da marca',
            '$appIcon = \'/var/www/html/themes/apollo/core/img/cloud-icone-verde-512.png\'; // APOLLO: nuvem da marca (nunca a logo horizontal com texto)',
            '$appIcon = \'/var/www/html/themes/apollo/core/img/cloud-pwa-512.png\'; // APOLLO v3: nuvem lisa atual (a -verde-512 era a pixelada antiga)',
        ],
        'replace' => '$appIcon = \'/var/www/html/themes/apollo/core/img/apollocloud-pwa-512.png\'; // APOLLO v4: marca nova (nuvem em camadas, jul/2026)',
        'desc'    => '2) icone de app -> nuvem Apollo (apollocloud-pwa-512.png)',
    ],
    [
        'file'    => '/var/www/html/apps/theming/lib/Controller/ThemingController.php',
        'search'  => "public function getManifest(string \$app): JSONResponse {\n",
        'replace' => "public function getManifest(string \$app): JSONResponse {\n\t\t\$app = 'core'; // APOLLO: 1 PWA unico (Apollo Cloud), sem PWA por app\n",
        'desc'    => '3) manifest de qualquer app -> core (1 PWA unico)',
    ],
    [
        'file'    => '/var/www/html/apps/theming/lib/Controller/ThemingController.php',
        // Âncora no "$responseJS = [" (ocorrência única) — "'name' => $name,"
        // sozinho aparece 2x no arquivo. Tabs reais do fonte do NC 33.0.6 (IconBuilder idêntico na 33.0.11).
        // v2 (17/nov/2026, APOLLO-397): marca nova — nome "Apollo Cloud" e
        // splash/barra BRANCOS. 'search' aceita o original do NC OU a v1 (#141414).
        'search'  => [
            "\t\t\$responseJS = [\n\t\t\t'name' => \$name,\n\t\t\t'short_name' => \$shortName,\n\t\t\t'start_url' => \$startUrl,\n\t\t\t'theme_color' => \$this->themingDefaults->getColorPrimary(),\n\t\t\t'background_color' => \$this->themingDefaults->getColorPrimary(),\n",
            "\t\t\$responseJS = [\n\t\t\t'name' => 'ApolloCloud', // APOLLO: nome fixo do PWA\n\t\t\t'short_name' => 'ApolloCloud',\n\t\t\t'start_url' => \$startUrl,\n\t\t\t'theme_color' => '#141414', // APOLLO: dark da marca (nao o verde primario)\n\t\t\t'background_color' => '#141414',\n",
        ],
        'replace' => "\t\t\$responseJS = [\n\t\t\t'name' => 'Apollo Cloud', // APOLLO v2: nome fixo do PWA (marca nova)\n\t\t\t'short_name' => 'Apollo Cloud',\n\t\t\t'start_url' => \$startUrl,\n\t\t\t'theme_color' => '#ffffff', // APOLLO v2: fundo branco da marca\n\t\t\t'background_color' => '#ffffff',\n",
        'desc'    => '4) PWA: nome Apollo Cloud + splash/barra brancos',
    ],
    [
        'file'    => '/var/www/html/apps/theming/lib/IconBuilder.php',
        // Âncora na assinatura + 1ª linha do try ("renderAppIcon($app, 512)"
        // também é única — o getFavicon usa 32 — mas a assinatura protege
        // contra refactor). O return antecipado deixa o resto do método
        // inalcançável de propósito (reverter = remover a linha APOLLO).
        // v4 (22/jul): migra do cloud-pwa-512 (marca antiga) p/ apollocloud-pwa-512.
        // 'search' aceita o original do NC OU a linha já patchada com a arte velha.
        'search'  => [
            "public function getTouchIcon(\$app) {\n\t\ttry {\n\t\t\t\$icon = \$this->renderAppIcon(\$app, 512);\n",
            "public function getTouchIcon(\$app) {\n\t\treturn @file_get_contents('/var/www/html/themes/apollo/core/img/cloud-pwa-512.png') ?: false; // APOLLO: PNG cru da nuvem (sem fundo/margens do compositor)\n\t\ttry {\n\t\t\t\$icon = \$this->renderAppIcon(\$app, 512);\n",
        ],
        'replace' => "public function getTouchIcon(\$app) {\n\t\treturn @file_get_contents('/var/www/html/themes/apollo/core/img/apollocloud-pwa-512.png') ?: false; // APOLLO: PNG cru da nuvem (sem fundo/margens do compositor)\n\t\ttry {\n\t\t\t\$icon = \$this->renderAppIcon(\$app, 512);\n",
        'desc'    => '5) touch icon -> PNG cru da nuvem (sem quadrado #141414/padding)',
    ],
];

$fail = 0;
foreach ($patches as $p) {
    $s = file_get_contents($p['file']);
    if ($s === false) { fwrite(STDERR, "ERRO: nao li {$p['file']}\n"); $fail = 1; continue; }
    if (strpos($s, $p['replace']) !== false) { echo "ja aplicado: {$p['desc']}\n"; continue; }
    $searches = is_array($p['search']) ? $p['search'] : [$p['search']];
    $done = false;
    foreach ($searches as $search) {
        $n = substr_count($s, $search);
        if ($n === 1) {
            file_put_contents($p['file'], str_replace($search, $p['replace'], $s));
            echo "aplicado: {$p['desc']}\n";
            $done = true;
            break;
        }
    }
    if (!$done) { fwrite(STDERR, "ERRO em '{$p['desc']}': nenhuma alternativa com match unico (NC mudou?). Pulado.\n"); $fail = 1; }
}
exit($fail);
