<?php
// PATCH APOLLO no Talk (spreed) — desliga a criação automática da conversa
// "Nota para si mesmo" (template do fornecedor: avatar 📝 no AZUL Nextcloud
// #0082c9, criada no 1º fetch de salas de CADA usuário). O spreed não tem
// config p/ isso (diferente de create_samples/changelog) → gate por config:
//   occ config:app:set spreed create_note_to_self --value=no
// O usuário ainda PODE criar a "Nota para si mesmo" manualmente (recurso
// user-initiated continua; só a criação automática morre).
//
// ⚠️ Reaplicar após UPGRADE do app spreed (custom_apps é sobrescrito):
//   docker cp patch-spreed-notetoself.php <c>:/tmp/ \
//   && docker exec -u www-data <c> php /tmp/patch-spreed-notetoself.php \
//   && docker exec <c> apachectl -k graceful   # opcache!
// Idempotente; aborta se o código do spreed mudou (0 ou >1 matches).

$file = '/var/www/html/custom_apps/spreed/lib/Listener/NoteToSelfListener.php';
$search = "if (\$event instanceof BeforeRoomsFetchEvent) {\n\t\t\t\$this->service->initialCreateNoteToSelfForUser(\$event->getUserId());";
$replace = "if (\$event instanceof BeforeRoomsFetchEvent) {\n\t\t\tif (\\OC::\$server->getConfig()->getAppValue('spreed', 'create_note_to_self', 'yes') !== 'yes') { return; } // APOLLO\n\t\t\t\$this->service->initialCreateNoteToSelfForUser(\$event->getUserId());";

$s = file_get_contents($file);
if ($s === false) { fwrite(STDERR, "ERRO: nao li $file\n"); exit(1); }
if (strpos($s, '// APOLLO') !== false) { echo "ja aplicado\n"; exit(0); }
$n = substr_count($s, $search);
if ($n !== 1) { fwrite(STDERR, "ERRO: esperava 1 match, achei $n (spreed mudou?). Abortado.\n"); exit(1); }
file_put_contents($file, str_replace($search, $replace, $s));
echo "aplicado: note-to-self automatico agora respeita spreed/create_note_to_self\n";
