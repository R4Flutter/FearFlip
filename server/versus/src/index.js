import { DurableObject } from 'cloudflare:workers';
import { MAX_BODY, MAX_FOUND, cleanCard, hash, query } from './players.js';
import { CODE, MAX_BYTES, MAX_PER_SECOND, PLAYERS, originAllowed } from './rules.js';

// VERSUS's relay (plans/12). Two players open /room/<CODE>; whatever one sends as binary (the game's own messages)
// goes to the other. Text frames belong to the room: it tells players {"peer":"joined"|"left"} and {"error":"full"},
// and a player's {"log":{...}} goes to the logs, never on. The runner's game is the referee, so the room only checks
// who comes in, how big and how fast (rules.js). Beside the rooms, the player directory: POST /player puts a
// player's card up, GET /players?q= finds cards by the start of a name or by FearFlip ID (Directory).

export default {
	async fetch(request, env) {
		const url = new URL(request.url);
		if (url.pathname === '/player' || url.pathname === '/players') return players(request, env, url);
		const code = url.pathname.match(/^\/room\/([^/]+)$/)?.[1];
		if (!code || !CODE.test(code)) return new Response('not found', { status: 404 });
		if (request.headers.get('Upgrade') !== 'websocket') return new Response('websocket only', { status: 426 });
		if (!originAllowed(request.headers.get('Origin'), env.ALLOWED_ORIGINS)) return new Response('forbidden', { status: 403 });
		// ponytail: one room = one Durable Object, billed as duration for its whole match (~330 five-minute rounds a
		// day free). Past ~$20/month, share per-region rooms through socket tags (plans/12).
		return env.ROOMS.getByName(code).fetch(request);
	},
};

// The player directory's two routes, for the pages a room lets in (a browser asks first, for the POST's JSON).
async function players(request, env, url) {
	const origin = request.headers.get('Origin');
	if (!originAllowed(origin, env.ALLOWED_ORIGINS)) return new Response('forbidden', { status: 403 });
	const cors = origin
		? { 'Access-Control-Allow-Origin': origin, 'Access-Control-Allow-Methods': 'GET, POST', 'Access-Control-Allow-Headers': 'Content-Type', Vary: 'Origin' }
		: {};
	const reply = (body, status = 200) => Response.json(body, { status, headers: cors });
	if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers: cors });
	const directory = env.DIRECTORY.getByName('players');
	if (request.method === 'GET' && url.pathname === '/players') {
		const ask = query(url.searchParams.get('q'));
		return reply({ players: ask ? await directory.search(ask) : [] });
	}
	if (request.method !== 'POST' || url.pathname !== '/player') return reply({ error: 'not found' }, 404);
	const text = await request.text();
	if (text.length > MAX_BODY) return reply({ error: 'too big' }, 413);
	let body = null;
	try {
		body = JSON.parse(text);
	} catch {
		// not JSON: no card
	}
	const card = cleanCard(body);
	if (!card) return reply({ error: 'bad card' }, 400);
	const taken = !(await directory.publish(card.id, await hash(card.secret), card.name, JSON.stringify(card.card)));
	return taken ? reply({ error: 'taken' }, 409) : reply({ ok: true });
}

// Every player's card, kept by FearFlip ID and searched by name. An ID belongs to the game whose secret put it up
// first; a second game that minted the same ID is told it's taken and mints another (Profile.publish).
// ponytail: one Durable Object holds every card. It answers far more requests a second than the free plan's 100,000
// a day allow; past that, move the table to D1 (the same SQL).
export class Directory extends DurableObject {
	constructor(ctx, env) {
		super(ctx, env);
		ctx.storage.sql.exec(`CREATE TABLE IF NOT EXISTS players (
			id TEXT PRIMARY KEY, owner TEXT NOT NULL, name TEXT NOT NULL, card TEXT NOT NULL, at INTEGER NOT NULL);
			CREATE INDEX IF NOT EXISTS players_by_name ON players (name)`);
	}

	// Puts a card up (or over its last one): false when `owner` (the secret's hash) isn't the one that holds `id`.
	publish(id, owner, name, card) {
		const sql = this.ctx.storage.sql;
		const held = sql.exec('SELECT owner FROM players WHERE id = ?', id).toArray()[0];
		if (held && held.owner !== owner) return false;
		sql.exec(`INSERT INTO players (id, owner, name, card, at) VALUES (?, ?, ?, ?, ?)
			ON CONFLICT (id) DO UPDATE SET name = excluded.name, card = excluded.card, at = excluded.at`, id, owner, name, card, Date.now());
		return true;
	}

	// The card under a FearFlip ID, or up to MAX_FOUND whose names start the same, A to Z: {...card, id, name}.
	search(ask) {
		const sql = this.ctx.storage.sql;
		const rows = ask.id
			? sql.exec('SELECT id, name, card FROM players WHERE id = ?', ask.id).toArray()
			: sql.exec('SELECT id, name, card FROM players WHERE name >= ? AND name < ? ORDER BY name LIMIT ?', ask.from, ask.to, MAX_FOUND).toArray();
		return rows.map((row) => ({ ...JSON.parse(row.card), id: row.id, name: row.name }));
	}
}

export class Room extends DurableObject {
	async fetch() {
		const [client, socket] = Object.values(new WebSocketPair());
		const here = this.ctx.getWebSockets();
		if (here.length >= PLAYERS) {
			socket.accept();
			socket.send(JSON.stringify({ error: 'full' }));
			socket.close(4001, 'full');
			return new Response(null, { status: 101, webSocket: client });
		}
		// Hibernation: a room waiting for a friend costs nothing.
		this.ctx.acceptWebSocket(socket);
		socket.serializeAttachment({ second: 0, count: 0 });
		if (here.length === 1) {
			for (const ws of [here[0], socket]) ws.send(JSON.stringify({ peer: 'joined' }));
		}
		return new Response(null, { status: 101, webSocket: client });
	}

	webSocketMessage(ws, message) {
		const size = typeof message === 'string' ? message.length : message.byteLength;
		if (size > MAX_BYTES) return this.drop(ws, 4002, 'too big');
		const second = Math.floor(Date.now() / 1000);
		const meter = ws.deserializeAttachment();
		meter.count = meter.second === second ? meter.count + 1 : 1;
		meter.second = second;
		ws.serializeAttachment(meter);
		if (meter.count > MAX_PER_SECOND) return this.drop(ws, 4003, 'too fast');
		if (typeof message === 'string') return this.log(message);
		for (const other of this.others(ws)) other.send(message);
	}

	webSocketClose(ws) {
		this.drop(ws, 1000, 'bye');
	}

	webSocketError(ws) {
		this.drop(ws, 1011, 'error');
	}

	// Close `ws` (if it isn't already) and tell whoever is left.
	drop(ws, code, reason) {
		try {
			ws.close(code, reason);
		} catch {
			// already closing
		}
		for (const other of this.others(ws)) other.send(JSON.stringify({ peer: 'left' }));
	}

	others(ws) {
		return this.ctx.getWebSockets().filter((other) => other !== ws && other.readyState === WebSocket.OPEN);
	}

	// A player's line for the dashboard's logs: {"log": {result, seconds, mode, ...}}. Anything else is ignored.
	log(text) {
		let line;
		try {
			line = JSON.parse(text);
		} catch {
			return;
		}
		if (line && typeof line.log === 'object' && line.log !== null) console.log(JSON.stringify({ room: this.ctx.id.name, ...line.log }));
	}
}
