<?php

declare(strict_types=1);

namespace OCA\ApolloTheme\Listeners;

use OCA\ApolloTheme\AppInfo\Application;
use OCP\App\IAppManager;
use OCP\AppFramework\Http\Events\BeforeLoginTemplateRenderedEvent;
use OCP\AppFramework\Http\Events\BeforeTemplateRenderedEvent;
use OCP\EventDispatcher\Event;
use OCP\EventDispatcher\IEventListener;
use OCP\IURLGenerator;
use OCP\Util;

/** @template-implements IEventListener<Event> */
class BeforeTemplateRenderedListener implements IEventListener {
	public function __construct(
		private IAppManager $appManager,
		private IURLGenerator $urlGenerator,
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
			// [apollo] Visualizador: trackpad não amplia a imagem sem querer (18/nov/2026)
			Util::addScript(Application::APP_ID, 'apollo-viewer-zoom');
		}
	}
}
