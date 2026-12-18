// [apollo] "Compartilhar" no menu de contexto do app Arquivos (30/set/2026).
// O NC 33 so oferece compartilhamento pela barra lateral; usuarios procuram no
// botao direito (pedido da direção). Registramos uma file action que abre a
// aba de compartilhamento da sidebar para o item clicado.
//
// Mecanica (conferida no dist do proprio 33.0.6, core-common.js mod 35810/70970
// e files-main.js — nao confiar em docs de versao antiga):
//  - registro: Map em window._nc_files_scope.v4_0.fileActions (chave = id) +
//    CustomEvent 'register:action' em .registry, que o menu escuta p/ recarregar;
//  - ASSINATURAS: o menu chama displayName/enabled/exec com OBJETO-CONTEXTO
//    {nodes, view, folder, contents} — NAO (nodes, view) nem (node, view, dir).
//    enabled fora desse contrato devolve false e o item some EM SILENCIO (o
//    filtro do menu ainda engole excecoes num try/catch).
(function () {
	'use strict';
	const ICONE = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path fill="currentColor" d="M18 16.08c-.76 0-1.44.3-1.96.77L8.91 12.7c.05-.23.09-.46.09-.7s-.04-.47-.09-.7l7.05-4.11c.54.5 1.25.81 2.04.81a3 3 0 0 0 3-3a3 3 0 0 0-3-3a3 3 0 0 0-3 3c0 .24.04.47.09.7L8.04 9.81C7.5 9.31 6.79 9 6 9a3 3 0 0 0-3 3a3 3 0 0 0 3 3c.79 0 1.5-.31 2.04-.81l7.12 4.16c-.05.21-.08.43-.08.65a2.92 2.92 0 0 0 5.84 0A2.92 2.92 0 0 0 18 16.08"/></svg>';
	const PERMISSAO_COMPARTILHAR = 16; // Permission.SHARE

	// aceita objeto-contexto {nodes:[...]}, lista [node] ou node solto
	function nosDoContexto(ctx) {
		if (!ctx) return null;
		if (Array.isArray(ctx)) return ctx;
		if (Array.isArray(ctx.nodes)) return ctx.nodes;
		if (ctx.path !== undefined || ctx.fileid !== undefined) return [ctx];
		return null;
	}

	const acao = {
		id: 'apollo-compartilhar',
		order: 1,
		displayName: () => 'Compartilhar',
		iconSvgInline: () => ICONE,
		enabled: (ctx) => {
			const nos = nosDoContexto(ctx);
			if (!nos || nos.length !== 1 || !nos[0]) return false;
			const n = nos[0];
			// sem info de permissao -> mostra; com info -> exige permissao de compartilhar
			if (typeof n.permissions === 'number' && n.permissions > 0) {
				return (n.permissions & PERMISSAO_COMPARTILHAR) !== 0;
			}
			return true;
		},
		exec: async (ctx) => {
			try {
				const nos = nosDoContexto(ctx);
				const n = nos && nos[0];
				if (!n || !window.OCA || !OCA.Files || !OCA.Files.Sidebar) return false;
				OCA.Files.Sidebar.setActiveTab('sharing');
				await OCA.Files.Sidebar.open(n.path);
				return null; // null = sem toast de sucesso/erro
			} catch (e) {
				console.error('[apollo] acao compartilhar falhou', e);
				return false;
			}
		},
	};

	function registrar() {
		const escopo = (window._nc_files_scope = window._nc_files_scope || {});
		const sg = (escopo.v4_0 = escopo.v4_0 || {});
		const mapa = (sg.fileActions = sg.fileActions || new Map());
		if (mapa.has(acao.id)) return;
		mapa.set(acao.id, acao);
		// so despacha se a lib ja criou o registry (TypedEventTarget); criar um
		// EventTarget cru aqui quebraria o dispatchTypedEvent das acoes nativas
		try {
			if (sg.registry && typeof sg.registry.dispatchEvent === 'function') {
				sg.registry.dispatchEvent(new CustomEvent('register:action', { detail: acao }));
			}
		} catch (e) { /* registro antes da UI montar dispensa o evento */ }
	}
	registrar();
	// scripts sao defer e a ordem varia por pagina: reafirmar e barato e idempotente
	document.addEventListener('DOMContentLoaded', registrar);
	window.addEventListener('load', registrar);
})();
