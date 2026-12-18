// Apollo Theme — troca a seta ↗ (U+2197) dos botões da tela de Ajuda
// (/settings/help) pelo ícone external-link do nosso set.
// Motivo: no Windows o U+2197 renderiza como EMOJI azul (ignora `color`), então
// não basta pintar preto. Como é um caractere no meio de um nó de texto, não dá
// p/ trocar só com CSS → aqui removemos o ↗ e anexamos um <span.apollo-ext-icon>;
// o apollo.css pinta esse span com o external-link (mask, preto).
'use strict';

function fixHelpButtons() {
	const btns = document.querySelectorAll('.help-content .button');
	for (const btn of btns) {
		if (btn.dataset.apolloArrow) {
			continue;
		}
		btn.dataset.apolloArrow = '1';
		let changed = false;
		for (const n of btn.childNodes) {
			if (n.nodeType === Node.TEXT_NODE && n.textContent.indexOf('↗') !== -1) {
				n.textContent = n.textContent.replace(/\s*↗\s*/g, ' ').replace(/\s+$/, '');
				changed = true;
			}
		}
		if (changed) {
			const span = document.createElement('span');
			span.className = 'apollo-ext-icon';
			span.setAttribute('aria-hidden', 'true');
			btn.appendChild(span);
		}
	}
}

if (document.readyState === 'loading') {
	document.addEventListener('DOMContentLoaded', fixHelpButtons);
} else {
	fixHelpButtons();
}
