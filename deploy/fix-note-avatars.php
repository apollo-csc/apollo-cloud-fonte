<?php
/**
 * Apollo Cloud — one-off: aplica o avatar Apollo (verde + documento) nas
 * "Nota para si mesmo" (Talk) JÁ EXISTENTES — o patch-spreed-note-avatar.php
 * só cobre as criadas dali em diante. Idempotente (re-setar = mesmo resultado).
 * Uso: docker cp fix-note-avatars.php <c>:/tmp/ &&
 *      docker exec -u www-data <c> php /tmp/fix-note-avatars.php
 */
require '/var/www/html/lib/base.php';

$image = new \OCP\Image();
$image->loadFromFile('/var/www/html/themes/apollo/core/img/talk-note-to-self-512.png');
if (!$image->valid()) {
	fwrite(STDERR, "ERRO: PNG do avatar ausente/inválido no tema\n");
	exit(1);
}

$db = \OC::$server->getDatabaseConnection();
$q = $db->getQueryBuilder();
$q->select('id')->from('talk_rooms')
	->where($q->expr()->eq('type', $q->createNamedParameter(6, \OCP\DB\QueryBuilder\IQueryBuilder::PARAM_INT))); // 6 = TYPE_NOTE_TO_SELF
$rows = $q->executeQuery()->fetchAll();

$manager = \OCP\Server::get(\OCA\Talk\Manager::class);
$avatarService = \OCP\Server::get(\OCA\Talk\Service\AvatarService::class);

foreach ($rows as $row) {
	$room = $manager->getRoomById((int)$row['id']);
	$avatarService->setAvatar($room, $image);
	echo 'room ' . $row['id'] . ' (' . $room->getName() . ") atualizado\n";
}
echo count($rows) . " nota(s) atualizada(s)\n";
