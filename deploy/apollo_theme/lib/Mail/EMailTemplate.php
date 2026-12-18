<?php

declare(strict_types=1);

/**
 * ApolloCloud — casca dos e-mails (16/set/2026).
 *
 * A mesma casca do ApolloAuth, do ApolloPlan e do ApolloDesk: fundo #0f1512,
 * card #1a221d, verde #2fe68c, Arial, logo do Cloud no topo à esquerda.
 *
 * COMO ENTRA EM VIGOR: o Nextcloud deixa trocar o modelo inteiro por uma classe
 * que estende \OC\Mail\EMailTemplate. Basta, em cada instância:
 *     occ config:system:set mail_template_class --value="OCA\ApolloTheme\Mail\EMailTemplate"
 * Sem essa chave, este arquivo é inerte — o que permitiu instalar e testar antes
 * de ligar.
 *
 * O QUE SE TROCA: só os FRAGMENTOS de HTML (as propriedades abaixo). A lógica —
 * ordem de montagem, texto puro, rodapé automático — continua a do Nextcloud.
 * Nada de método sobrescrito, de propósito: é o que mais quebra ao subir versão.
 *
 * ⚠️ O CONTRATO QUE NÃO PODE SER QUEBRADO. Parte dos fragmentos passa por
 * vsprintf() com uma lista FIXA de valores, na ordem abaixo. Usar um %N$s além
 * do que a lista tem derruba o envio com ValueError; usar % solto (ex.: "100%")
 * também. Nesses, porcentagem literal se escreve "%%".
 *     header       [cor, urlDaLogo, nome, dimensõesDaLogo]
 *     heading      [título]
 *     bodyText     [texto]
 *     listItem     [ícone, texto]
 *     button       [cor, cor, url, cor, corTexto, corTexto, texto]
 *     buttonGroup  [cor, cor, urlEsq, cor, corTexto, corTexto, textoEsq, urlDir, textoDir]
 *     footer       [texto]
 * Os demais (head, tail, bodyBegin, bodyEnd, listBegin, listEnd) são
 * concatenados CRUS — neles "%" é literal e "%%" sairia duplicado.
 * Conferido contra lib/private/Mail/EMailTemplate.php do Nextcloud 33.0.6.
 *
 * ⚠️ Nowdoc (<<<'EOF', com aspas) em todos: no heredoc comum o PHP tentaria
 * interpolar "$s" de "%2$s" como variável. O Nextcloud contorna com "%2\$s";
 * aqui o nowdoc elimina o problema.
 *
 * A COR DO TEMA (%1$s) É IGNORADA de propósito: o Nextcloud manda a cor
 * primária da instância, e a casca é fixa em #2fe68c para os quatro Clouds
 * saírem iguais aos demais apps.
 *
 * O card é dividido em dois: o TÍTULO (heading) abre a metade de cima, com os
 * cantos de cima arredondados, e o CORPO (bodyBegin) a de baixo. É porque o
 * Nextcloud insere o título ANTES de abrir o corpo — não dá para pôr os dois
 * dentro de uma célula só sem reescrever a lógica de montagem.
 */

namespace OCA\ApolloTheme\Mail;

class EMailTemplate extends \OC\Mail\EMailTemplate {
	protected string $head = <<<'EOF'
<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="light dark">
<meta name="supported-color-schemes" content="light dark">
<title></title>
<!--[if mso]>
<style type="text/css">
table {border-collapse:collapse;}
td, a, span {font-family: Arial, Helvetica, sans-serif !important;}
</style>
<![endif]-->
</head>
<body style="margin:0; padding:0; background-color:#0f1512;" bgcolor="#0f1512">
<table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%" style="background-color:#0f1512;" bgcolor="#0f1512">
<tr>
<td align="center" style="padding:32px 16px;">
<table role="presentation" cellpadding="0" cellspacing="0" border="0" width="600" style="width:600px; max-width:600px;">
EOF;

	protected string $tail = <<<'EOF'
</table>
</td>
</tr>
</table>
</body>
</html>
EOF;

	protected string $header = <<<'EOF'
<tr>
<td align="left" style="padding:0 8px 20px 8px;">
<img src="https://app.apolloauth.com.br/media/public/branding/apollocloud-lockup-email.png" alt="%3$s" width="168" style="display:block; width:168px; height:auto; border:0;">
</td>
</tr>
EOF;

	protected string $heading = <<<'EOF'
<tr>
<td style="background-color:#1a221d; border-radius:12px 12px 0 0; padding:40px 40px 0 40px; font-family:Arial, Helvetica, sans-serif; font-size:22px; line-height:28px; mso-line-height-rule:exactly; color:#f2f7f4; font-weight:bold;" bgcolor="#1a221d">
%1$s
</td>
</tr>
EOF;

	protected string $bodyBegin = <<<'EOF'
<tr>
<td style="background-color:#1a221d; border-radius:0 0 12px 12px; padding:16px 40px 36px 40px;" bgcolor="#1a221d">
<table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%">
EOF;

	protected string $bodyText = <<<'EOF'
<tr>
<td style="font-family:Arial, Helvetica, sans-serif; font-size:16px; line-height:24px; mso-line-height-rule:exactly; color:#c3cdc7; padding-bottom:16px;">
%1$s
</td>
</tr>
EOF;

	protected string $listBegin = <<<'EOF'
<tr>
<td style="padding-bottom:16px;">
<table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%">
EOF;

	protected string $listItem = <<<'EOF'
<tr>
<td width="28" valign="top" style="width:28px; padding:2px 8px 8px 0;">%1$s</td>
<td valign="top" style="font-family:Arial, Helvetica, sans-serif; font-size:16px; line-height:24px; mso-line-height-rule:exactly; color:#c3cdc7; padding-bottom:8px;">%2$s</td>
</tr>
EOF;

	protected string $listEnd = <<<'EOF'
</table>
</td>
</tr>
EOF;

	protected string $button = <<<'EOF'
<tr>
<td align="left" style="padding:8px 0 16px 0;">
<table role="presentation" cellpadding="0" cellspacing="0" border="0">
<tr>
<td align="center" bgcolor="#2fe68c" style="background-color:#2fe68c; border-radius:8px;">
<a href="%3$s" style="display:block; padding:14px 32px; font-family:Arial, Helvetica, sans-serif; font-size:16px; line-height:20px; mso-line-height-rule:exactly; font-weight:bold; color:#0c2b1a; text-decoration:none; border-radius:8px;">%7$s</a>
</td>
</tr>
</table>
</td>
</tr>
EOF;

	protected string $buttonGroup = <<<'EOF'
<tr>
<td align="left" style="padding:8px 0 16px 0;">
<table role="presentation" cellpadding="0" cellspacing="0" border="0">
<tr>
<td align="center" bgcolor="#2fe68c" style="background-color:#2fe68c; border-radius:8px;">
<a href="%3$s" style="display:block; padding:14px 28px; font-family:Arial, Helvetica, sans-serif; font-size:16px; line-height:20px; mso-line-height-rule:exactly; font-weight:bold; color:#0c2b1a; text-decoration:none; border-radius:8px;">%7$s</a>
</td>
<td width="12" style="width:12px; font-size:0; line-height:0;">&nbsp;</td>
<td align="center" style="border:1px solid #2b352f; border-radius:8px;">
<a href="%8$s" style="display:block; padding:13px 28px; font-family:Arial, Helvetica, sans-serif; font-size:16px; line-height:20px; mso-line-height-rule:exactly; font-weight:bold; color:#c3cdc7; text-decoration:none; border-radius:8px;">%9$s</a>
</td>
</tr>
</table>
</td>
</tr>
EOF;

	protected string $bodyEnd = <<<'EOF'
</table>
</td>
</tr>
EOF;

	protected string $footer = <<<'EOF'
<tr>
<td style="padding:24px 8px 0 8px; font-family:Arial, Helvetica, sans-serif; font-size:12px; line-height:18px; mso-line-height-rule:exactly; color:#7d8781;">
%1$s
</td>
</tr>
EOF;
}
