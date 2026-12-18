<?php

declare(strict_types=1);

// Apollo Theme — injeta o CSS da marca em TODAS as páginas (logadas e login).
// Mesmo par de eventos usado pelo app oficial theming_customcss; a diferença é
// que aqui o CSS é um ARQUIVO ESTÁTICO do app (css/apollo.css), sem UI de
// edição e sem valor em config — o contratante não tem onde mexer.

namespace OCA\ApolloTheme\AppInfo;

use OCA\ApolloTheme\Listeners\BeforeTemplateRenderedListener;
use OCA\ApolloTheme\Listeners\TemaClaroListener;
use OCP\AppFramework\App;
use OCP\AppFramework\Bootstrap\IBootContext;
use OCP\AppFramework\Bootstrap\IBootstrap;
use OCP\AppFramework\Bootstrap\IRegistrationContext;
use OCP\AppFramework\Http\Events\BeforeLoginTemplateRenderedEvent;
use OCP\AppFramework\Http\Events\BeforeTemplateRenderedEvent;
use OCP\User\Events\UserFirstTimeLoggedInEvent;

class Application extends App implements IBootstrap {
	public const APP_ID = 'apollo_theme';

	public function __construct() {
		parent::__construct(self::APP_ID);
	}

	public function register(IRegistrationContext $context): void {
		$context->registerEventListener(BeforeTemplateRenderedEvent::class, BeforeTemplateRenderedListener::class);
		$context->registerEventListener(BeforeLoginTemplateRenderedEvent::class, BeforeTemplateRenderedListener::class);
		// conta nova nasce no tema claro (marca nova, 17/nov/2026)
		$context->registerEventListener(UserFirstTimeLoggedInEvent::class, TemaClaroListener::class);
	}

	public function boot(IBootContext $context): void {
	}
}
