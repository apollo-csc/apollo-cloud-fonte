// Apollo Theme — link do código-fonte (AGPL-3.0, seção 13; APOLLO-541).
// Põe o link em três lugares, todos de template do servidor (sem Vue):
//   1. tela de entrada: rodapé (footer.guest-box), depois do slogan;
//   2. Configurações > Informações pessoais: a linha de crédito do Nextcloud
//      (.development-notice, 2º <p>), que o tema deixava sem link;
//   3. Ajuda & privacidade: um botão a mais em .help-content__body.
// Endereço e textos vêm do estado inicial "apollo_theme-fonte", montado pelo
// BeforeTemplateRenderedListener (config source_url + tradução pt_BR). Sem
// estado ou com endereço que não seja https, não faz nada.
'use strict';

const ID_ESTADO = 'initial-state-apollo_theme-fonte';

export function lerEstado(doc = document) {
	const el = doc.getElementById(ID_ESTADO);
	if (!el || !el.value) {
		return null;
	}
	try {
		const bytes = Uint8Array.from(atob(el.value), (c) => c.charCodeAt(0));
		const estado = JSON.parse(new TextDecoder().decode(bytes));
		if (!estado || typeof estado.url !== 'string' || !/^https:\/\/[^\s"'<>]+$/i.test(estado.url)) {
			return null;
		}
		return estado;
	} catch (e) {
		return null;
	}
}

function criarLink(doc, url, texto, classe) {
	const a = doc.createElement('a');
	a.href = url;
	a.target = '_blank';
	a.rel = 'noreferrer noopener';
	a.textContent = texto;
	if (classe) {
		a.className = classe;
	}
	return a;
}

// 1. Rodapé da tela de entrada (antes do login).
export function linkEntrada(doc, estado) {
	const rodape = doc.querySelector('footer.guest-box');
	if (!rodape || rodape.querySelector('.apollo-fonte')) {
		return false;
	}
	const p = doc.createElement('p');
	p.className = 'apollo-fonte apollo-fonte--entrada';
	p.append(estado.entrada.texto + ' ', criarLink(doc, estado.url, estado.entrada.link));
	rodape.appendChild(p);
	// O Nextcloud esconde o rodapé quando não há slogan; o aviso da licença
	// precisa aparecer mesmo assim.
	rodape.classList.remove('hidden');
	return true;
}

// 2. Linha de crédito de Informações pessoais.
export function linkCredito(doc, estado) {
	const p = doc.querySelector('.development-notice > p:nth-of-type(2)');
	if (!p || p.classList.contains('apollo-fonte')) {
		return false;
	}
	p.replaceChildren(estado.credito.texto + ' ', criarLink(doc, estado.url, estado.credito.link));
	p.classList.add('apollo-fonte', 'apollo-fonte--credito');
	return true;
}

// 3. Botão em Ajuda & privacidade, no mesmo estilo dos outros.
export function linkAjuda(doc, estado) {
	const corpo = doc.querySelector('.help-content__body');
	if (!corpo || corpo.querySelector('.apollo-fonte')) {
		return false;
	}
	const a = criarLink(doc, estado.url, estado.ajuda.link, 'button apollo-fonte apollo-fonte--ajuda');
	// já nasce com o ícone do nosso set (o apollo-external.mjs não precisa tratar)
	a.dataset.apolloArrow = '1';
	const icone = doc.createElement('span');
	icone.className = 'apollo-ext-icon';
	icone.setAttribute('aria-hidden', 'true');
	a.appendChild(icone);
	corpo.appendChild(a);
	return true;
}

export function aplicar(doc = document) {
	const estado = lerEstado(doc);
	if (!estado) {
		return { entrada: false, credito: false, ajuda: false };
	}
	return {
		entrada: linkEntrada(doc, estado),
		credito: linkCredito(doc, estado),
		ajuda: linkAjuda(doc, estado),
	};
}

if (typeof document !== 'undefined' && document.getElementById) {
	if (document.readyState === 'loading') {
		document.addEventListener('DOMContentLoaded', () => aplicar(document));
	} else {
		aplicar(document);
	}
}
