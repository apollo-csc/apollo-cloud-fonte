<?php

declare(strict_types=1);

// Apollo Theme — link do código-fonte (AGPL-3.0, seção 13; APOLLO-541).
// O endereço NUNCA fica no código: vem da configuração do app, gravada pelo
// instalador (SOURCE_URL ou SOURCE_TAG) e apontando para a tag do espelho
// público apollo-csc/apollo-cloud-fonte da versão que está rodando:
//   occ config:app:set apollo_theme source_url --value=<url https da tag>
// Sem valor válido, nenhum link aparece (e a tela fica como antes).

namespace OCA\ApolloTheme;

final class Fonte {
	/** Chave em oc_appconfig (app apollo_theme). */
	public const CHAVE_CONFIG = 'source_url';

	/** Nome do estado inicial lido por js/apollo-fonte.mjs. */
	public const ESTADO = 'fonte';

	private const TAMANHO_MAXIMO = 2048;

	/**
	 * Devolve a URL se for um endereço https absoluto e seguro para ir num
	 * href; senão null (o link não aparece).
	 */
	public static function urlValida(?string $url): ?string {
		if ($url === null) {
			return null;
		}
		$url = trim($url);
		if ($url === '' || strlen($url) > self::TAMANHO_MAXIMO) {
			return null;
		}
		// Sem espaço, aspas, sinais de tag nem caracteres de controle.
		if (preg_match('/[\s"\'<>\\\\`\x00-\x1F\x7F]/', $url) === 1) {
			return null;
		}
		$partes = parse_url($url);
		if ($partes === false) {
			return null;
		}
		if (strtolower($partes['scheme'] ?? '') !== 'https') {
			return null;
		}
		if (($partes['host'] ?? '') === '' || isset($partes['user']) || isset($partes['pass'])) {
			return null;
		}
		return $url;
	}
}
