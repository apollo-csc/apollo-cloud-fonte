<?php
// Apollo Cloud — e-mail legível no modo escuro do Outlook/Gmail (25/ago/2026).
// O template do NC trava background:#fff!important; clientes em dark mode
// clareiam o texto mas respeitam o fundo travado => texto claro sobre branco
// (reportado pela direção no welcome mail). Sem o !important o cliente
// inverte o CONJUNTO (fundo escuro + texto claro) e o e-mail fica legível
// nos dois mundos. + meta color-scheme declarando suporte.
// Idempotente; reaplicar após upgrade (como os demais patches conscientes).
$f = "/var/www/html/lib/private/Mail/EMailTemplate.php";
$c = file_get_contents($f);
$orig = $c;
$c = str_replace("background:#fff!important", "background:#fff", $c);
$meta = "\t<meta name=\"color-scheme\" content=\"light dark\">\n\t<meta name=\"supported-color-schemes\" content=\"light dark\">\n";
if (strpos($c, 'name="color-scheme"') === false) {
    $c = str_replace("\t<meta name=\"viewport\" content=\"width=device-width\">\n",
                     "\t<meta name=\"viewport\" content=\"width=device-width\">\n" . $meta, $c);
}
// Logo do cabecalho: em CLI (cron/occ - TODA notificacao por e-mail) o
// getLogo() do theming retorna vazio e a <img src> vira a RAIZ do site =>
// imagem quebrada no cliente. Fallback p/ a rota real da logo do theming.
$busca = '$logoUrl = $this->urlGenerator->getAbsoluteURL($this->themingDefaults->getLogo(false));';
$troca = $busca
    . "
		// [apollo] CLI: getLogo() vazio => src seria a raiz do site (img quebrada)"
    . "
		if (rtrim(\$logoUrl, '/') === rtrim(\$this->urlGenerator->getAbsoluteURL('/'), '/')) {"
    . "
			\$logoUrl = \$this->urlGenerator->getAbsoluteURL('/index.php/apps/theming/image/logo');"
    . "
		}";
if (strpos($c, '[apollo] CLI: getLogo()') === false && strpos($c, $busca) !== false) {
    $c = str_replace($busca, $troca, $c);
}

if ($c === $orig) { echo "[apollo] mail-darkmode: ja aplicado (no-op)\n"; exit(0); }
if (strpos($c, "background:#fff!important") !== false || strpos($c, 'name="color-scheme"') === false) {
    fwrite(STDERR, "[apollo] mail-darkmode: padrao nao casou como esperado — NAO gravado\n"); exit(1);
}
file_put_contents($f, $c);
echo "[apollo] mail-darkmode: aplicado\n";
