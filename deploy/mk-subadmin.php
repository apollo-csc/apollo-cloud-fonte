<?php
// Torna um usuário SUBADMIN (admin de grupo) — não existe occ p/ isso.
// Uso: php mk-subadmin.php <uid> <gid>
require_once '/var/www/html/lib/base.php';
[$_, $uid, $gid] = $argv + [null, 'cliente-admin', 'co-acme'];
$user = \OC::$server->getUserManager()->get($uid);
$group = \OC::$server->getGroupManager()->get($gid);
if (!$user || !$group) { fwrite(STDERR, "usuario ou grupo nao encontrado\n"); exit(1); }
$subAdmin = \OC::$server->get(\OCP\Group\ISubAdmin::class);
if ($subAdmin->isSubAdminOfGroup($user, $group)) { echo "ja era subadmin\n"; exit(0); }
$subAdmin->createSubAdmin($user, $group);
echo "ok: $uid agora e subadmin de $gid\n";
