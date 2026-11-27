import { DurableObject } from 'cloudflare:workers';
import { ID, INVITE_MS, MAX_BODY, MAX_FOUND, ONLINE_MS, cleanCard, cleanHere, cleanInvite, hash, query } from './players.js';
import { CODE, MAX_BYTES, MAX_PER_SECOND, originAllowed, refusal } from './rules.js';

// VERSUS's relay (plans/12). Two players open /room/<CODE>?as=make|join&id=<FearFlip ID>; whatever one sends as binary
// (the game's own messages) goes to the other. Text frames belong to the room: it tells players {"peer":"joined"|"left"}
// and why one can't come in ({"error":"full"|"taken"|"closed"|"self"}, rules.js refusal), and a player's {"log":{...}}
// goes to the logs, never on. The runner's game is the referee, so the room only checks
// who comes in, how big and how fast (rules.js). Beside the rooms, the player directory: POST /player puts a
// player's card up, GET /players?q= finds cards by the start of a name or by FearFlip ID (Directory), and the friends
// drawer's two: POST /here (you're on the dashboard: your friends' cards with how long ago each was, and the invites
// waiting for you) and POST /invite (a friend, to your VERSUS room).

export default {
	async fetch(request, env) {
		const url = new URL(request.url);
		if (DIRECTORY_ROUTES.includes(url.pathname)) return players(request, env, url);
		const code = url.pathname.match(/^\/room\/([^/]+)$/)?.[1];
		if (!code || !CODE.test(code)) return new Response('not found', { status: 404 });
		if (request.headers.get('Upgrade') !== 'websocket') return new Response('websocket only', { status: 426 });
		if (!originAllowed(request.headers.get('Origin'), env.ALLOWED_ORIGINS)) return new Response('forbidden', { status: 403 });
		// ponytail: one room = one Durable Object, billed as duration for its whole match (~330 five-minute rounds a
		// day free). Past ~$20/month, share per-region rooms through socket tags (plans/12).
		return env.ROOMS.getByName(code).fetch(request);
	},
};

const DIRECTORY_ROUTES = ['/player', '/players', '/here', '/invite'];

// The player directory's routes, for the pages a room lets in (a browser asks first, for the POST's JSON).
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
	if (request.method !== 'POST' || url.pathname === '/players') return reply({ error: 'not found' }, 404);
	const text = await request.text();
	if (text.length > MAX_BODY) return reply({ error: 'too big' }, 413);
	let body = null;
	try {
		body = JSON.parse(text);
	} catch {
		// not JSON: no card
	}
	if (url.pathname === '/here') {
		const here = cleanHere(body);
		if (!here) return reply({ error: 'bad here' }, 400);
		const answer = await directory.here(here.id, await hash(here.secret), here.friends);
		return answer ? reply(answer) : reply({ error: 'taken' }, 409);
	}
	if (url.pathname === '/invite') {
		const invite = cleanInvite(body);
		if (!invite) return reply({ error: 'bad invite' }, 400);
		const refused = await directory.invite(invite.id, await hash(invite.secret), invite.to, invite.room);
		return refused ? reply({ error: refused }, refused === 'no player' ? 404 : 403) : reply({ ok: true });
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
			CREATE INDEX IF NOT EXISTS players_by_name ON players (name);
			CREATE TABLE IF NOT EXISTS presence (id TEXT PRIMARY KEY, seen INTEGER NOT NULL);
			CREATE TABLE IF NOT EXISTS invites (
				to_id TEXT NOT NULL, from_id TEXT NOT NULL, room TEXT NOT NULL, at INTEGER NOT NULL, PRIMARY KEY (to_id, from_id));
			CREATE TABLE IF NOT EXISTS lists (id TEXT PRIMARY KEY, friends TEXT NOT NULL);
			CREATE TABLE IF NOT EXISTS friendships (from_id TEXT NOT NULL, to_id TEXT NOT NULL, PRIMARY KEY (from_id, to_id));
			CREATE INDEX IF NOT EXISTS friendships_to ON friendships (to_id)`);
	}

	// The game that holds `id` is on its dashboard now. Answers `friends`' cards (the IDs the directory has), each with
	// `online` and `ago` (seconds since that game's last "here", -1 for never), the invites waiting for `id` (its holder
	// only), newest first, and who `added` it: the players whose own list holds `id` while `friends` doesn't hold them
	// (user, 24 Nov 2026: a friend list both sides see; the drawer offers ADD BACK). null when another game holds `id`.
	// An ID with no card up yet still hears about its friends, but nobody sees it here until its card is up
	// (Profile.publish comes first on the dashboard), and its list counts for nobody until then.
	// ponytail: a "here" every 20 s from every open dashboard; past the free plan's requests, stretch Profile.HERE_EVERY
	// while the drawer is shut. A list is written only when it changed.
	here(id, owner, friends) {
		const sql = this.ctx.storage.sql;
		const now = Date.now();
		const held = sql.exec('SELECT owner FROM players WHERE id = ?', id).toArray()[0];
		if (held && held.owner !== owner) return null;
		if (held) {
			sql.exec('INSERT INTO presence (id, seen) VALUES (?, ?) ON CONFLICT (id) DO UPDATE SET seen = excluded.seen', id, now);
			this.keepList(id, friends);
		}
		sql.exec('DELETE FROM invites WHERE at < ?', now - INVITE_MS);
		const rows = friends.length
			? sql.exec(`SELECT players.id, name, card, seen FROM players LEFT JOIN presence ON presence.id = players.id
				WHERE players.id IN (${friends.map(() => '?').join(', ')}) ORDER BY name`, ...friends).toArray()
			: [];
		const waiting = held
			? sql.exec(`SELECT from_id, room, invites.at, name, card FROM invites JOIN players ON players.id = from_id
				WHERE to_id = ? ORDER BY invites.at DESC`, id).toArray()
			: [];
		const adders = held
			? sql.exec(`SELECT players.id, name, card, seen FROM friendships JOIN players ON players.id = from_id
				LEFT JOIN presence ON presence.id = from_id WHERE to_id = ? ORDER BY name LIMIT ?`, id, MAX_FOUND).toArray()
			: [];
		const since = (at) => (at == null ? -1 : Math.max(0, Math.floor((now - at) / 1000)));
		const card = (row) => ({ ...JSON.parse(row.card), id: row.id, name: row.name, online: row.seen != null && now - row.seen < ONLINE_MS, ago: since(row.seen) });
		return {
			friends: rows.map(card),
			invites: waiting.map((row) => ({ ...JSON.parse(row.card), id: row.from_id, name: row.name, room: row.room, ago: since(row.at) })),
			added: adders.filter((row) => !friends.includes(row.id)).map(card),
		};
	}

	// `id`'s friend list as its last "here" sent it, kept as who-added-whom rows (only when it changed).
	keepList(id, friends) {
		const sql = this.ctx.storage.sql;
		const list = JSON.stringify([...friends].sort());
		if (sql.exec('SELECT friends FROM lists WHERE id = ?', id).toArray()[0]?.friends === list) return;
		sql.exec('DELETE FROM friendships WHERE from_id = ?', id);
		for (const to of friends) sql.exec('INSERT OR IGNORE INTO friendships (from_id, to_id) VALUES (?, ?)', id, to);
		sql.exec('INSERT INTO lists (id, friends) VALUES (?, ?) ON CONFLICT (id) DO UPDATE SET friends = excluded.friends', id, list);
	}

	// `id` (the game holding it) asks `to` into VERSUS room `room`; a second invite to the same friend replaces the
	// first. '' when it's waiting for them, else why not: 'not yours' (no card up under `id` from this game) or
	// 'no player' (no card under `to`).
	invite(id, owner, to, room) {
		const sql = this.ctx.storage.sql;
		const held = sql.exec('SELECT owner FROM players WHERE id = ?', id).toArray()[0];
		if (!held || held.owner !== owner) return 'not yours';
		if (sql.exec('SELECT id FROM players WHERE id = ?', to).toArray().length === 0) return 'no player';
		sql.exec(`INSERT INTO invites (to_id, from_id, room, at) VALUES (?, ?, ?, ?)
			ON CONFLICT (to_id, from_id) DO UPDATE SET room = excluded.room, at = excluded.at`, to, id, room, Date.now());
		return '';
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
	async fetch(request) {
		const url = new URL(request.url);
		const id = url.searchParams.get('id') ?? '';
		const player = ID.test(id) ? id : '';
		const [client, socket] = Object.values(new WebSocketPair());
		const here = this.others(null);
		const refused = refusal(here.map((ws) => ws.deserializeAttachment()?.id ?? ''), url.searchParams.get('as'), player);
		if (refused) {
			socket.accept();
			socket.send(JSON.stringify({ error: refused.error }));
			socket.close(refused.code, refused.error);
			return new Response(null, { status: 101, webSocket: client });
		}
		// Hibernation: a room waiting for a friend costs nothing.
		this.ctx.acceptWebSocket(socket);
		socket.serializeAttachment({ second: 0, count: 0, id: player });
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
