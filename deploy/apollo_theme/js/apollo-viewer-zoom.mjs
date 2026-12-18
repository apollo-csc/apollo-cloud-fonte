// [apollo] Visualizador de imagens: o trackpad não amplia a imagem sem querer (18/nov/2026).
// O Viewer do NC 33 (app viewer 6.0.0, Images.vue updateZoom) aplica 10% de zoom
// a CADA evento "wheel", até 5x, qualquer que seja o tamanho do evento. O trackpad
// do Mac manda dezenas de eventos pequenos por gesto — inclusive a inércia de uma
// rolagem feita na lista antes do clique —, e a imagem abria ampliada e cortada
// (caso relatado por um cliente). Aqui, antes do Viewer (captura no document):
//  1. o zoom passa a ser proporcional ao quanto se rolou: um passo a cada 50 px
//     (25 px na pinça do trackpad / Ctrl+roda, que o navegador marca com ctrlKey).
//     Um "clique" de roda de mouse = um passo; um toque leve no trackpad = nada;
//  2. gesto que começou fora da imagem (inércia da lista) não vira zoom. Gesto =
//     eventos com menos de 250 ms entre si.
// Duplo clique continua dando zoom. Se o Viewer for corrigido no core, este arquivo sai.
(function () {
	'use strict'
	let acumulado = 0
	let ultimoEvento = 0
	let gestoDeFora = false
	document.addEventListener('wheel', (e) => {
		const agora = performance.now()
		const gestoNovo = agora - ultimoEvento > 250
		ultimoEvento = agora
		const alvo = e.target
		const naImagem = alvo instanceof Element && alvo.matches('img, video') && !!alvo.closest('#viewer')
		if (gestoNovo) {
			gestoDeFora = !naImagem
			acumulado = 0
		}
		if (!naImagem) return
		const segura = () => { e.preventDefault(); e.stopImmediatePropagation() }
		if (gestoDeFora) return segura()
		// deltaMode 1 = linhas (Firefox com mouse), 2 = páginas
		const px = e.deltaY * (e.deltaMode === 1 ? 40 : e.deltaMode === 2 ? 800 : 1)
		if (Math.sign(px) !== Math.sign(acumulado)) acumulado = 0
		acumulado += px
		const passo = e.ctrlKey ? 25 : 50
		if (Math.abs(acumulado) < passo) return segura()
		// segue para o Viewer (um passo); a sobra fica para o próximo, sem estocar
		acumulado = Math.sign(acumulado) * Math.min(Math.abs(acumulado) - passo, passo)
	}, { capture: true, passive: false })
})()
