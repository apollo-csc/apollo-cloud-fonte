<?php

declare(strict_types=1);

// Testes do validador de endereço do código-fonte (APOLLO-541).
// Uso: php deploy/testes/apollo-541/fonte-url.php   (sai 1 se algum falhar)
// Também confere que as traduções pt_BR (.js e .json) estão iguais e que a
// versão do app subiu (cache dos navegadores).

require __DIR__ . '/../../apollo_theme/lib/Fonte.php';

use OCA\ApolloTheme\Fonte;

$falhas = 0;
function confere(bool $ok, string $nome): void {
	global $falhas;
	echo ($ok ? 'ok    ' : 'FALHOU') . "  $nome\n";
	if (!$ok) {
		$falhas++;
	}
}

$tag = 'https://github.com/apollo-csc/apollo-cloud-fonte/tree/33.0.11-apollo-1.1.5';
confere(Fonte::urlValida($tag) === $tag, 'aceita a URL da tag do espelho');
confere(Fonte::urlValida("  $tag \n") === $tag, 'tira espaço das pontas');
confere(Fonte::urlValida('HTTPS://exemplo.org/x') === 'HTTPS://exemplo.org/x', 'esquema em maiúscula');

$recusadas = [
	'nulo' => null,
	'vazio' => '',
	'só espaço' => '   ',
	'http' => 'http://github.com/apollo-csc/apollo-cloud-fonte',
	'javascript:' => 'javascript:alert(1)',
	'data:' => 'data:text/html,oi',
	'relativa' => '/apps/files',
	'sem host' => 'https:///caminho',
	'com usuário' => 'https://user:pw@github.com/x',
	'com espaço no meio' => 'https://github.com/a b',
	'com aspas' => 'https://github.com/a"onmouseover="x',
	'com <' => 'https://github.com/<script>',
	'com crase' => 'https://github.com/`x`',
	'com barra invertida' => 'https://github.com\\@evil.org',
	'com quebra de linha' => "https://github.com/a\nb",
	'grande demais' => 'https://github.com/' . str_repeat('a', 2100),
];
foreach ($recusadas as $nome => $url) {
	confere(Fonte::urlValida($url) === null, "recusa: $nome");
}

// Traduções: o .json e o .js têm de ter as mesmas frases.
$dir = __DIR__ . '/../../apollo_theme/l10n';
$json = json_decode((string)file_get_contents("$dir/pt_BR.json"), true);
confere(is_array($json) && isset($json['translations']), 'pt_BR.json é JSON válido');
$js = (string)file_get_contents("$dir/pt_BR.js");
$ok = preg_match('/OC\.L10N\.register\(\s*"apollo_theme",\s*(\{.*\}),\s*"([^"]+)"\s*\);/s', $js, $m) === 1;
confere($ok, 'pt_BR.js no formato OC.L10N.register');
if ($ok && is_array($json)) {
	confere(json_decode($m[1], true) == $json['translations'], 'pt_BR.js e pt_BR.json com as mesmas traduções');
	confere($m[2] === $json['pluralForm'], 'mesma regra de plural');
}
$listener = (string)file_get_contents(__DIR__ . '/../../apollo_theme/lib/Listeners/BeforeTemplateRenderedListener.php');
preg_match_all('/\$l->t\(\'([^\']+)\'\)/', $listener, $frases);
confere(count($frases[1]) === 5, 'listener tem as 5 frases do link');
foreach ($frases[1] as $f) {
	confere(isset($json['translations'][$f]) && $json['translations'][$f] !== '', "traduzida: $f");
}

$info = simplexml_load_file(__DIR__ . '/../../apollo_theme/appinfo/info.xml');
confere(version_compare((string)$info->version, '1.1.5', '>='), 'versão do app >= 1.1.5');

echo $falhas === 0 ? "\nTUDO OK\n" : "\n$falhas FALHA(S)\n";
exit($falhas === 0 ? 0 : 1);
