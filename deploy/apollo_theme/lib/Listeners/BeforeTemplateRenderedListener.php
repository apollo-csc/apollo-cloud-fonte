<?php

declare(strict_types=1);

namespace OCA\ApolloTheme\Listeners;

use OCA\ApolloTheme\AppInfo\Application;
use OCA\ApolloTheme\Fonte;
use OCP\App\IAppManager;
use OCP\AppFramework\Http\Events\BeforeLoginTemplateRenderedEvent;
use OCP\AppFramework\Http\Events\BeforeTemplateRenderedEvent;
use OCP\AppFramework\Services\IInitialState;
use OCP\EventDispatcher\Event;
use OCP\EventDispatcher\IEventListener;
use OCP\IAppConfig;
use OCP\IURLGenerator;
use OCP\L10N\IFactory;
use OCP\Util;

/** @template-implements IEventListener<Event> */
class BeforeTemplateRenderedListener implements IEventListener {
	public function __construct(
		private IAppManager $appManager,
		private IURLGenerator $urlGenerator,
		private IAppConfig $appConfig,
		private IInitialState $initialState,
		private IFactory $l10nFactory,
	) {
	}

	public function handle(Event $event): void {
		if (!$event instanceof BeforeTemplateRenderedEvent && !$event instanceof BeforeLoginTemplateRenderedEvent) {
			return;
		}
		// Link explícito com ?v=<versão do app>: o Apache serve o asset com
		// Cache-Control de ~6 meses, então SEM ?v= o navegador nunca rebaixaria
		// (o addStyle não versionou na página de login). Bump da <version> no
		// info.xml a cada mudança de CSS = cache-bust.
		$href = $this->urlGenerator->linkTo(Application::APP_ID, 'css/apollo.css')
			. '?v=' . $this->appManager->getAppVersion(Application::APP_ID);
		Util::addHeader('link', ['rel' => 'stylesheet', 'href' => $href]);

		// Só nas páginas logadas (não no login): pequeno JS que troca a seta ↗
		// (emoji azul no Windows) dos botões da tela de Ajuda pelo external-link
		// do nosso set. Carregado como asset do app → respeita a CSP (nonce) e é
		// cache-busted pela <version>.
		if ($event instanceof BeforeTemplateRenderedEvent) {
			Util::addScript(Application::APP_ID, 'apollo-external');
			// [apollo] "Compartilhar" no menu de contexto do Arquivos (30/set/2026)
			Util::addScript(Application::APP_ID, 'apollo-share-action');
			// [apollo] Visualizador: trackpad não amplia a imagem sem querer (18/nov/2026)
			Util::addScript(Application::APP_ID, 'apollo-viewer-zoom');
		}

		$this->linkCodigoFonte();
	}

	/**
	 * [apollo] Código-fonte (AGPL-3.0 §13; APOLLO-541): em todas as páginas,
	 * logadas e de entrada. O JS põe o link no rodapé da tela de entrada, na
	 * linha de crédito de Informações pessoais e em Ajuda & privacidade.
	 * Endereço da configuração (Fonte::CHAVE_CONFIG); textos na tradução.
	 */
	private function linkCodigoFonte(): void {
		$url = Fonte::urlValida(
			$this->appConfig->getValueString(Application::APP_ID, Fonte::CHAVE_CONFIG, '')
		);
		if ($url === null) {
			return;
		}
		$l = $this->l10nFactory->get(Application::APP_ID);
		$this->initialState->provideInitialState(Fonte::ESTADO, [
			'url' => $url,
			'entrada' => [
				'texto' => $l->t('Apollo Cloud is free software:'),
				'link' => $l->t('source code (AGPL-3.0)'),
			],
			'credito' => [
				'texto' => $l->t('Apollo Cloud is based on Nextcloud and is free software:'),
				'link' => $l->t('source code (AGPL-3.0 license)'),
			],
			'ajuda' => [
				'link' => $l->t('Source code (AGPL license)'),
			],
		]);
		Util::addScript(Application::APP_ID, 'apollo-fonte');
	}
}
