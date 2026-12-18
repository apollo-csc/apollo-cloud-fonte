<?php
// make-ico.php <png-fonte> <ico-destino>
// Gera um favicon .ico MULTI-SIZE (16/32/48/64) a partir de um PNG, via Imagick
// (presente na imagem oficial do Nextcloud). Necessário porque subir um PNG cru
// como favicon faz o NC servi-lo com Content-Type image/x-icon → o Chrome rejeita
// e cai no favicon por-app (grid do dashboard quebrado).
// v2 (13/jul): FILTER_POINT (nearest, era p/ a arte PIXEL aposentada) →
// FILTER_LANCZOS — a nuvem lisa/gradiente precisa de reamostragem suave.
// Alfa é preservado (favicon = nuvem CRUA transparente, decisão da direção).
$src = $argv[1] ?? '/tmp/apollocloud-pwa-512.png';
$dst = $argv[2] ?? '/tmp/favicon-apollo.ico';
if (!is_file($src)) { fwrite(STDERR, "fonte não encontrada: $src\n"); exit(1); }

$ico = new Imagick();
foreach ([16, 32, 48, 64] as $size) {
    $frame = new Imagick();
    $frame->readImage($src);
    $frame->resizeImage($size, $size, Imagick::FILTER_LANCZOS, 1);
    $frame->setImageFormat('ico');
    $ico->addImage($frame);
}
$ico->setImageFormat('ico');
$ico->writeImages($dst, true);
echo "favicon ICO multi-size gerado: $dst\n";
