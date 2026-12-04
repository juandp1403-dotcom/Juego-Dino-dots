// Entrega el juego y guarda las partidas en PostgreSQL.
// La conexión sale solo de la variable de entorno DATABASE_URL. Sin ella, el juego funciona y guarda en el navegador.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import pg from 'pg';

const WEB = path.join(import.meta.dirname, 'web');
const TIPOS = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };
const ARCHIVOS = new Set(fs.readdirSync(WEB));
const MAX_PARTIDA = 64 * 1024;
const UN_ANIO = 365 * 24 * 3600;

// Con "sslmode=require", que cifre sin exigir un certificado público (el de Coolify es propio).
const url = process.env.DATABASE_URL?.replace('sslmode=require', 'sslmode=require&uselibpqcompat=true');
const base = url ? new pg.Pool({ connectionString: url, max: 5, connectionTimeoutMillis: 5000 }) : null;
base?.on('error', e => console.error('Base de datos:', e.message));

if (!base) console.log('Sin DATABASE_URL: las partidas solo se guardan en el navegador.');
else base.query('SELECT count(*) FROM jugador').then(
	r => console.log(`Base de datos conectada: ${r.rows[0].count} partidas.`),
	e => console.error(e.code === '42P01' ? 'Faltan las tablas: ejecuta base_de_datos.sql.' : `No se pudo conectar a la base de datos: ${e.message}`));

async function guardar(p) {
	const dinos = Array.from({ length: 5 }, (_, i) => p.dinos[i] ?? null);
	const mochila = [p.pocion, p.hierba_med, p.superpocion, p.dinero];
	const c = await base.connect();
	try {
		await c.query('BEGIN');
		const { rows: [j] } = await c.query('SELECT id_dinos, id_mochila FROM jugador WHERE codigo = $1 FOR UPDATE', [p.id]);
		if (j) {
			await c.query('UPDATE equipo SET dino_1 = $1, dino_2 = $2, dino_3 = $3, dino_4 = $4, dino_5 = $5 WHERE id_dinos = $6', [...dinos, j.id_dinos]);
			await c.query('UPDATE mochila SET pocion = $1, hierba_med = $2, superpocion = $3, dinero = $4 WHERE id_mochila = $5', [...mochila, j.id_mochila]);
			await c.query('UPDATE jugador SET nombre = $1, escenario = $2, avance = $3, guardado = now() WHERE codigo = $4', [p.nombre, p.escenario, p.avance, p.id]);
		} else {
			await c.query(`WITH e AS (INSERT INTO equipo (dino_1, dino_2, dino_3, dino_4, dino_5) VALUES ($1, $2, $3, $4, $5) RETURNING id_dinos),
				m AS (INSERT INTO mochila (pocion, hierba_med, superpocion, dinero) VALUES ($6, $7, $8, $9) RETURNING id_mochila)
				INSERT INTO jugador (nombre, escenario, avance, codigo, id_dinos, id_mochila) SELECT $10, $11, $12, $13, id_dinos, id_mochila FROM e, m`,
				[...dinos, ...mochila, p.nombre, p.escenario, p.avance, p.id]);
		}
		await c.query('COMMIT');
	} catch (e) {
		await c.query('ROLLBACK').catch(() => {});
		throw e;
	} finally {
		c.release();
	}
}

async function leer(req) {
	let texto = '';
	for await (const parte of req.setEncoding('utf8')) {
		texto += parte;
		if (texto.length > MAX_PARTIDA) return null;
	}
	try { return JSON.parse(texto); } catch { return null; }
}

async function partida(req, res) {
	const fin = (estado, cuerpo = '', cabeceras = {}) => res.writeHead(estado, { 'Cache-Control': 'no-store', ...cabeceras }).end(cuerpo);
	if (!base) return fin(503);
	if (req.method === 'GET') {
		const id = /(?:^|; )partida=([0-9a-f]{32})(?:;|$)/.exec(req.headers.cookie ?? '')?.[1];
		const { rows: [j] } = id ? await base.query('SELECT avance FROM jugador WHERE codigo = $1', [id]) : { rows: [] };
		return j ? fin(200, JSON.stringify(j.avance), { 'Content-Type': 'application/json' }) : fin(204);
	}
	if (req.method !== 'POST') return fin(405);
	const p = await leer(req);
	if (!/^[0-9a-f]{32}$/.test(p?.id) || !Array.isArray(p.dinos)) return fin(400, '', { Connection: 'close' });
	await guardar(p);
	// El navegador recuerda cuál es su partida, por si pierde el archivo guardado.
	const segura = req.headers['x-forwarded-proto'] === 'https' ? '; Secure' : '';
	fin(204, '', { 'Set-Cookie': `partida=${p.id}; Max-Age=${UN_ANIO}; Path=/api; HttpOnly; SameSite=Strict${segura}` });
}

function archivo(req, res, ruta) {
	const nombre = ruta === '/' ? 'index.html' : ruta.slice(1);
	if (!ARCHIVOS.has(nombre)) return res.writeHead(404).end();
	const gzip = ARCHIVOS.has(nombre + '.gz') && /\bgzip\b/.test(req.headers['accept-encoding'] ?? '');
	const real = path.join(WEB, gzip ? nombre + '.gz' : nombre);
	const { size, mtimeMs } = fs.statSync(real);
	const etag = `"${size}-${Math.round(mtimeMs)}"`;
	// no-cache: el navegador pregunta si hay versión nueva antes de usar la suya.
	const cabeceras = { 'Cache-Control': 'no-cache', ETag: etag, Vary: 'Accept-Encoding' };
	if (req.headers['if-none-match'] === etag) return res.writeHead(304, cabeceras).end();
	res.writeHead(200, { ...cabeceras, 'Content-Type': TIPOS[path.extname(nombre)] ?? 'application/octet-stream',
		'Content-Length': size, ...(gzip && { 'Content-Encoding': 'gzip' }) });
	if (req.method === 'HEAD') return res.end();
	fs.createReadStream(real).on('error', () => res.destroy()).pipe(res);
}

http.createServer(async (req, res) => {
	try {
		const ruta = req.url.split('?')[0];
		if (ruta === '/api/partida') await partida(req, res);
		else archivo(req, res, ruta);
	} catch (e) {
		console.error('Error:', e.message);
		if (!res.headersSent) res.writeHead(500).end();
	}
}).listen(process.env.PORT ?? 80);
