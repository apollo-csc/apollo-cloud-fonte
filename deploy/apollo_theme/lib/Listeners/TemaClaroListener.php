<?php

declare(strict_types=1);

namespace OCA\ApolloTheme\Listeners;

use OCP\EventDispatcher\Event;
use OCP\EventDispatcher\IEventListener;
use OCP\IConfig;
use OCP\User\Events\UserFirstTimeLoggedInEvent;

/**
 * Conta nova nasce no TEMA CLARO (marca nova, 17/nov/2026, APOLLO-397).
 *
 * O Nextcloud, sem escolha gravada, usa "Automático" (segue o tema do
 * aparelho). O brandbook manda o claro como padrão, mas sem tirar a escolha
 * (enforce_theme tiraria). Então, no PRIMEIRO login, gravamos ["light"] —
 * só se a pessoa ainda não tiver escolhido nada. Depois ela troca à vontade
 * em Configurações pessoais → Aparência.
 * Primeiro login (e não "usuário criado") porque as contas do SSO nascem pelo
 * backend do user_oidc, que não passa pelo evento de criação.
 *
 * @template-implements IEventListener<Event>
 */
class TemaClaroListener implements IEventListener {
	public function __construct(
		private IConfig $config,
	) {
	}

	public function handle(Event $event): void {
		if (!$event instanceof UserFirstTimeLoggedInEvent) {
			return;
		}
		$uid = $event->getUser()->getUID();
		if ($this->config->getUserValue($uid, 'theming', 'enabled-themes', '') === '') {
			$this->config->setUserValue($uid, 'theming', 'enabled-themes', '["light"]');
		}
	}
}
