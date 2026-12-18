// Teste de ponta a ponta do link do código-fonte (APOLLO-541) num Nextcloud
// de teste com o apollo_theme habilitado. Usa só Node (>= 22) e um Chrome
// headless, falando o protocolo DevTools direto (sem dependências).
//
// Uso:
//   NC_URL=http://127.0.0.1:8099  NC_USER=comum  NC_PASS_FILE=/caminho/senha \
//   CHROME=/caminho/chrome-headless-shell  ESPERADO=com-link|sem-link \
//   [SHOTS=/pasta/para/capturas]  node deploy/testes/apollo-541/e2e-fonte.mjs
//
// ESPERADO=com-link: com source_url gravado, confere os três links (entrada,
//   Informações pessoais, Ajuda) com o endereço do estado inicial.
// ESPERADO=sem-link: sem source_url, confere que nenhum link aparece e que a
//   frase antiga de Informações pessoais continua (sem quebrar a tela).
// A senha vem de arquivo para não ir à linha de comando nem ao log.

import { spawn } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync, mkdirSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const NC = (process.env.NC_URL || 'http://127.0.0.1:8099').replace(/\/$/, '');
const USER = process.env.NC_USER || 'comum';
const PASS = readFileSync(process.env.NC_PASS_FILE, 'utf8').trim();
const CHROME = process.env.CHROME || 'chrome-headless-shell';
const ESPERADO = process.env.ESPERADO || 'com-link';
const SHOTS = process.env.SHOTS || '';
const PORTA = 9300 + Math.floor(Math.random() * 500);

let falhas = 0;
function confere(ok, nome, extra = '') {
	console.log(`${ok ? 'ok    ' : 'FALHOU'}  ${nome}${extra ? '  (' + extra + ')' : ''}`);
	if (!ok) falhas++;
}

const perfil = mkdtempSync(join(tmpdir(), 'e2e-fonte-'));
const chrome = spawn(CHROME, [
	`--remote-debugging-port=${PORTA}`, `--user-data-dir=${perfil}`,
	'--no-first-run', '--no-sandbox', '--window-size=1280,900', '--lang=pt-BR', 'about:blank',
], { stdio: 'ignore' });

const espera = (ms) => new Promise((r) => setTimeout(r, ms));

async function conectar() {
	for (let i = 0; i < 50; i++) {
		try {
			const lista = await (await fetch(`http://127.0.0.1:${PORTA}/json/list`)).json();
			const pagina = lista.find((t) => t.type === 'page');
			if (pagina) return pagina.webSocketDebuggerUrl;
		} catch { /* ainda subindo */ }
		await espera(200);
	}
	throw new Error('Chrome não respondeu');
}

let ws; let seq = 0; const pendentes = new Map(); const ouvintes = [];
function cdp(method, params = {}) {
	const id = ++seq;
	ws.send(JSON.stringify({ id, method, params }));
	return new Promise((resolve, reject) => pendentes.set(id, { resolve, reject }));
}
function aoEvento(nome) {
	return new Promise((resolve) => ouvintes.push({ nome, resolve }));
}

async function avaliar(expr) {
	const r = await cdp('Runtime.evaluate', { expression: expr, awaitPromise: true, returnByValue: true });
	if (r.exceptionDetails) throw new Error(r.exceptionDetails.text + ' ' + (r.exceptionDetails.exception?.description || ''));
	return r.result.value;
}

async function ir(url) {
	const carregou = aoEvento('Page.loadEventFired');
	await cdp('Page.navigate', { url });
	await carregou;
}

async function esperarPor(expr, ms = 15000) {
	const fim = Date.now() + ms;
	while (Date.now() < fim) {
		if (await avaliar(expr)) return true;
		await espera(250);
	}
	return false;
}

async function captura(nome) {
	if (!SHOTS) return;
	mkdirSync(SHOTS, { recursive: true });
	const { data } = await cdp('Page.captureScreenshot', { format: 'png' });
	writeFileSync(join(SHOTS, `${ESPERADO}-${nome}.png`), Buffer.from(data, 'base64'));
}

// Lê o estado inicial do jeito do app, para comparar com o href na tela.
const URL_ESTADO = `(() => { const el = document.getElementById('initial-state-apollo_theme-fonte');
	if (!el) return null; try { return JSON.parse(new TextDecoder().decode(Uint8Array.from(atob(el.value), c => c.charCodeAt(0)))).url; } catch (e) { return 'ilegivel'; } })()`;

async function principal() {
	ws = new WebSocket(await conectar());
	await new Promise((r) => ws.addEventListener('open', r, { once: true }));
	ws.addEventListener('message', (ev) => {
		const m = JSON.parse(ev.data);
		if (m.id && pendentes.has(m.id)) {
			const p = pendentes.get(m.id); pendentes.delete(m.id);
			m.error ? p.reject(new Error(m.error.message)) : p.resolve(m.result);
		} else if (m.method) {
			for (let i = ouvintes.length - 1; i >= 0; i--) {
				if (ouvintes[i].nome === m.method) { ouvintes[i].resolve(m.params); ouvintes.splice(i, 1); }
			}
		}
	});
	await cdp('Page.enable');
	await cdp('Runtime.enable');
	const erros = [];
	ws.addEventListener('message', (ev) => {
		const m = JSON.parse(ev.data);
		if (m.method === 'Runtime.exceptionThrown') erros.push(m.params.exceptionDetails?.exception?.description || m.params.exceptionDetails?.text);
	});

	// 1. Tela de entrada (sem login)
	await ir(`${NC}/index.php/login`);
	await esperarPor(`document.readyState === 'complete'`);
	await espera(800);
	const urlEstado = await avaliar(URL_ESTADO);
	const entrada = await avaliar(`(() => { const a = document.querySelector('footer.guest-box .apollo-fonte--entrada a');
		const f = document.querySelector('footer.guest-box');
		return { href: a?.getAttribute('href') || null, texto: a?.closest('p')?.textContent || null,
			visivel: !!a && a.getClientRects().length > 0 && getComputedStyle(f).display !== 'none' && getComputedStyle(a).visibility !== 'hidden',
			alvo: a?.target || null, rel: a?.rel || null }; })()`);
	await captura('1-entrada');
	if (ESPERADO === 'com-link') {
		confere(typeof urlEstado === 'string' && urlEstado.startsWith('https://'), 'entrada: estado inicial com a URL', urlEstado);
		confere(entrada.href === urlEstado, 'entrada: link aponta para a URL configurada', entrada.href);
		confere(entrada.visivel, 'entrada: link visível');
		confere(entrada.alvo === '_blank' && /noopener/.test(entrada.rel), 'entrada: abre em nova aba com noopener');
		confere(/código-fonte/.test(entrada.texto || ''), 'entrada: texto em português', entrada.texto);
	} else {
		confere(urlEstado === null, 'entrada: sem estado inicial');
		confere(entrada.href === null, 'entrada: nenhum link');
	}

	// Login
	await avaliar(`(() => {
		const set = (sel, v) => { const el = document.querySelector(sel); const d = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value');
			d.set.call(el, v); el.dispatchEvent(new Event('input', { bubbles: true })); el.dispatchEvent(new Event('change', { bubbles: true })); };
		set('#user', ${JSON.stringify(USER)}); set('#password', ${JSON.stringify(PASS)}); })()`);
	const navegou = aoEvento('Page.loadEventFired');
	await avaliar(`document.querySelector('form[name="login"] button[type="submit"], .login-form button[type="submit"]').click()`);
	await Promise.race([navegou, espera(20000)]);
	const logado = await esperarPor(`!!document.querySelector('#body-user, body#body-user, [data-user]') || document.body?.id === 'body-user'`, 20000);
	confere(logado, `login como ${USER}`);

	// 2. Informações pessoais
	await ir(`${NC}/index.php/settings/user`);
	await esperarPor(`!!document.querySelector('.development-notice')`);
	await espera(800);
	const credito = await avaliar(`(() => { const p = document.querySelector('.development-notice > p:nth-of-type(2)');
		const a = p?.querySelector('a.apollo-fonte, a');
		const estilo = p ? getComputedStyle(p) : null; const depois = p ? getComputedStyle(p, '::after').content : null;
		return { existe: !!p, classe: p?.className || '', texto: p?.innerText || '', fonte: estilo?.fontSize, depois,
			href: p?.classList.contains('apollo-fonte') ? a?.getAttribute('href') : null,
			visivel: !!a && a.getClientRects().length > 0 && getComputedStyle(a).display !== 'none' && parseFloat(getComputedStyle(a).fontSize) > 0 }; })()`);
	await avaliar(`document.querySelector('.development-notice')?.scrollIntoView({ block: 'center' })`);
	await captura('2-informacoes-pessoais');
	if (ESPERADO === 'com-link') {
		confere(credito.href === urlEstado, 'Informações pessoais: link aponta para a URL configurada', credito.href);
		confere(credito.visivel, 'Informações pessoais: link visível');
		confere(credito.depois === 'none' || credito.depois === 'normal', 'Informações pessoais: sem a frase fixa antiga por cima', credito.depois);
		confere(/baseado no Nextcloud/.test(credito.texto) && /código-fonte/.test(credito.texto), 'Informações pessoais: texto em português', credito.texto);
	} else {
		confere(credito.existe && !credito.classe.includes('apollo-fonte'), 'Informações pessoais: sem link novo');
		confere(/código-fonte sob AGPL/.test(credito.depois || ''), 'Informações pessoais: frase antiga continua', credito.depois);
	}

	// 3. Ajuda e privacidade
	await ir(`${NC}/index.php/settings/help`);
	await esperarPor(`!!document.querySelector('.help-content__body')`);
	await espera(800);
	const ajuda = await avaliar(`(() => { const a = document.querySelector('.help-content__body a.apollo-fonte--ajuda');
		return { href: a?.getAttribute('href') || null, texto: a?.textContent?.trim() || null,
			visivel: !!a && a.getClientRects().length > 0 && getComputedStyle(a).display !== 'none',
			botoes: document.querySelectorAll('.help-content__body a.button').length,
			icones: a ? a.querySelectorAll('.apollo-ext-icon').length : 0 }; })()`);
	await captura('3-ajuda');
	if (ESPERADO === 'com-link') {
		confere(ajuda.href === urlEstado, 'Ajuda: botão aponta para a URL configurada', ajuda.href);
		confere(ajuda.visivel, 'Ajuda: botão visível');
		confere(ajuda.icones === 1, 'Ajuda: um ícone só (sem duplicar com o apollo-external)', String(ajuda.icones));
		confere(/Código-fonte/.test(ajuda.texto || ''), 'Ajuda: texto em português', ajuda.texto);
	} else {
		confere(ajuda.href === null, 'Ajuda: nenhum botão novo');
	}

	// Idempotência: rodar de novo não duplica.
	if (ESPERADO === 'com-link') {
		const n = await avaliar(`import(document.querySelector('script[src*="apollo-fonte"]').src).then(m => { m.aplicar(document); return document.querySelectorAll('.apollo-fonte--ajuda').length; })`);
		confere(n === 1, 'aplicar() duas vezes não duplica o botão', String(n));
	}
	const nossos = erros.filter((e) => /apollo/i.test(e || ''));
	confere(nossos.length === 0, 'sem erro de JavaScript do apollo_theme', nossos.join(' | '));
}

try {
	await principal();
} catch (e) {
	console.error('ERRO:', e.message);
	falhas++;
} finally {
	try { ws?.close(); } catch { /* */ }
	chrome.kill('SIGKILL');
	await espera(300);
	rmSync(perfil, { recursive: true, force: true });
}
console.log(falhas === 0 ? '\nTUDO OK' : `\n${falhas} FALHA(S)`);
process.exit(falhas === 0 ? 0 : 1);
