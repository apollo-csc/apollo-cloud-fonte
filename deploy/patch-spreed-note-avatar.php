<?php
/**
 * Apollo Cloud — patch: avatar da "Nota para si mesmo" (Talk/spreed).
 * O NoteToSelfService cria a nota com avatar de emoji 📝 sobre AZUL Nextcloud
 * (#0082c9, hardcoded). Troca por avatar Apollo: fundo #2FE68C + ícone de
 * documento (file-text do set sistema-ui), PNG 512² servido pelo tema em
 * /themes/apollo/core/img/talk-note-to-self-512.png (sobrevive a upgrade do NC;
 * o PATCH em si NÃO sobrevive a upgrade do app spreed → reaplicar).
 * Fallback: se o PNG sumir, cai no emoji sobre o verde da marca.
 *
 * Uso: docker cp patch-spreed-note-avatar.php <c>:/tmp/ &&
 *      docker exec -u www-data <c> php /tmp/patch-spreed-note-avatar.php
 *      && docker exec <c> apachectl -k graceful   (opcache!)
 * Idempotente (marcador: apolloNoteAvatar).
 */
$file = '/var/www/html/custom_apps/spreed/lib/Service/NoteToSelfService.php';
$code = file_get_contents($file);
if ($code === false) {
	fwrite(STDERR, "ERRO: não li $file\n");
	exit(1);
}
if (str_contains($code, 'apolloNoteAvatar')) {
	echo "já aplicado — nada a fazer\n";
	exit(0);
}
$orig = "\$this->avatarService->setAvatarFromEmoji(\$room, '📝', '0082c9');";
$new = <<<'PHP'
$apolloNoteAvatar = new \OCP\Image(); // Apollo (patch): nota = verde da marca + documento
		$apolloNoteAvatar->loadFromFile('/var/www/html/themes/apollo/core/img/talk-note-to-self-512.png');
		if ($apolloNoteAvatar->valid()) {
			$this->avatarService->setAvatar($room, $apolloNoteAvatar);
		} else {
			$this->avatarService->setAvatarFromEmoji($room, '📝', '2FE68C');
		}
PHP;
if (!str_contains($code, $orig)) {
	fwrite(STDERR, "ERRO: linha original não encontrada (upgrade do spreed mudou o código?)\n");
	exit(1);
}
file_put_contents($file, str_replace($orig, $new, $code));
echo "patch aplicado em $file\n";
