import { DurableObject } from 'cloudflare:workers';
import { nameAllowed } from './names.js';
import {
	ID, INVITE_MS, MAX_BODY, MAX_FOUND, ONLINE_MS, REPORTS_TO_HIDE, cleanAbout, cleanCard, cleanHere, cleanInvite, cleanUninvite, hash, query,
} from './players.js';
import {
	ALONE_MS, CLOSED, CODE, HOLD_ALONE_MS, HOLD_MATCH_MS, HOLD_MS, MATCH_MS, MAX_BYTES, MAX_PENDING, MAX_PER_SECOND, PENDING_MS, PLAYERS,
	REFUSALS, TOGETHER_MS, originAllowed, refusal, staleSince,
} from './rules.js';

// VERSUS's relay (plans/12, seats in plans/18). Two players open /room/<CODE>?as=make|join&id=<FearFlip ID>&seats=1;
// whatever one sends as binary (the game's own messages) goes to the other. Text frames belong to the room: it tells
// players their own seat ({"seat": token, "n": number}), {"peer":"joined"|"left"|"away"|"back", "n"} and why one can't
// come in ({"error":"full"|"taken"|"closed"|"self"|"seat"}, rules.js refusal), and a player's {"log":{...}} goes to the
// logs, never on. A game without seats=1 (an older one) hears only joined and left, with no number. The runner's game is the referee, so the room only checks
// who comes in, how big and how fast (rules.js). Beside the rooms, the player directory: POST /player puts a
// player's card up, GET /players?q= finds cards by the start of a name or by FearFlip ID (Directory), and the friends
// drawer's two: POST /here (you're on the dashboard: your friends' cards with how long ago each was, and the invites
// waiting for you) and POST /invite (a friend, to your VERSUS room), taken back by POST /uninvite. Moderation (audit H-05): a name on names.js's
// lists is refused, POST /block stops a player's invites and adds reaching you, POST /report hides a card from
// everyone once REPORTS_TO_HIDE players reported it, and GET /reports + POST /review (only with env.REVIEW_KEY, a
// secret: `npx wrangler secret put REVIEW_KEY`) let you look and clear or ban.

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

const DIRECTORY_ROUTES = ['/player', '/players', '/here', '/invite', '/uninvite', '/block', '/report', '/reports', '/review'];
// The review key must be at least this long to count (a short one would be guessable).
const MIN_REVIEW_KEY = 16;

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
	const reviewer = (key) => typeof env.REVIEW_KEY === 'string' && env.REVIEW_KEY.length >= MIN_REVIEW_KEY && key === env.REVIEW_KEY;
	if (request.method === 'GET' && url.pathname === '/reports') {
		if (!reviewer(url.searchParams.get('key'))) return reply({ error: 'not found' }, 404);
		return reply({ reports: await directory.reports() });
	}
	if (request.method !== 'POST' || url.pathname === '/players' || url.pathname === '/reports') return reply({ error: 'not found' }, 404);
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
	if (url.pathname === '/uninvite') {
		const back = cleanUninvite(body);
		if (!back) return reply({ error: 'bad uninvite' }, 400);
		const refused = await directory.uninvite(back.id, await hash(back.secret), back.room);
		return refused ? reply({ error: refused }, 403) : reply({ ok: true });
	}
	if (url.pathname === '/block' || url.pathname === '/report') {
		const about = cleanAbout(body);
		if (!about) return reply({ error: 'bad ' + url.pathname.slice(1) }, 400);
		const owner = await hash(about.secret);
		const refused = url.pathname === '/block'
			? await directory.block(about.id, owner, about.player, about.on)
			: await directory.report(about.id, owner, about.player);
		return refused ? reply({ error: refused }, refused === 'no player' ? 404 : 403) : reply({ ok: true });
	}
	if (url.pathname === '/review') {
		if (!reviewer(body?.key)) return reply({ error: 'not found' }, 404);
		if (typeof body.player !== 'string' || !ID.test(body.player) || !['clear', 'ban'].includes(body.verdict)) return reply({ error: 'bad review' }, 400);
		await directory.review(body.player, body.verdict);
		return reply({ ok: true });
	}
	const card = cleanCard(body);
	if (!card) return reply({ error: 'bad card' }, 400);
	if (!nameAllowed(card.name)) return reply({ error: 'name' }, 422); // Profile.publish asks for another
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
			CREATE INDEX IF NOT EXISTS friendships_to ON friendships (to_id);
			CREATE TABLE IF NOT EXISTS blocks (from_id TEXT NOT NULL, to_id TEXT NOT NULL, PRIMARY KEY (from_id, to_id));
			CREATE TABLE IF NOT EXISTS reports (player TEXT NOT NULL, from_id TEXT NOT NULL, at INTEGER NOT NULL, PRIMARY KEY (player, from_id));
			CREATE TABLE IF NOT EXISTS hidden (id TEXT PRIMARY KEY, why TEXT NOT NULL, at INTEGER NOT NULL)`);
	}

	// The game that holds `id` is on its dashboard now. Answers `friends`' cards (the IDs the directory has), each with
	// `online` and `ago` (seconds since that game's last "here", -1 for never), the invites waiting for `id` (its holder
	// only), newest first, and who `added` it: the players whose own list holds `id` while `friends` doesn't hold them
	// (user, 24 Nov 2026: a friend list both sides see; the drawer offers ADD BACK). null when another game holds `id`.
	// An ID with no card up yet still hears about its friends, but nobody sees it here until its card is up
	// (Profile.publish comes first on the dashboard), and its list counts for nobody until then.
	// ponytail: a "here" every 60 s from every idle dashboard (20 s with the drawer open or in a room: Profile.HERE_IDLE,
	// audit MP-05). A list is written only when it changed.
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
		// Nobody you blocked, and no card hidden by reports, reaches you as an invite or an add.
		const unwanted = 'from_id NOT IN (SELECT to_id FROM blocks WHERE from_id = ?) AND from_id NOT IN (SELECT id FROM hidden)';
		const waiting = held
			? sql.exec(`SELECT from_id, room, invites.at, name, card FROM invites JOIN players ON players.id = from_id
				WHERE to_id = ? AND ${unwanted} ORDER BY invites.at DESC`, id, id).toArray()
			: [];
		const adders = held
			? sql.exec(`SELECT players.id, name, card, seen FROM friendships JOIN players ON players.id = from_id
				LEFT JOIN presence ON presence.id = from_id WHERE to_id = ? AND ${unwanted} ORDER BY name LIMIT ?`, id, id, MAX_FOUND).toArray()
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
		// Blocked by `to`: it looks sent, but it never waits for them (a block tells the blocked player nothing).
		if (sql.exec('SELECT 1 FROM blocks WHERE from_id = ? AND to_id = ?', to, id).toArray().length) return '';
		sql.exec(`INSERT INTO invites (to_id, from_id, room, at) VALUES (?, ?, ?, ?)
			ON CONFLICT (to_id, from_id) DO UPDATE SET room = excluded.room, at = excluded.at`, to, id, room, Date.now());
		return '';
	}

	// `id` takes back its invites to `room`, whoever they went to. '' when done, else 'not yours'.
	uninvite(id, owner, room) {
		const refused = this.owns(id, owner);
		if (refused) return refused;
		this.ctx.storage.sql.exec('DELETE FROM invites WHERE from_id = ? AND room = ?', id, room);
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
		const shown = 'id NOT IN (SELECT id FROM hidden)';
		const rows = ask.id
			? sql.exec(`SELECT id, name, card FROM players WHERE id = ? AND ${shown}`, ask.id).toArray()
			: sql.exec(`SELECT id, name, card FROM players WHERE name >= ? AND name < ? AND ${shown} ORDER BY name LIMIT ?`, ask.from, ask.to, MAX_FOUND).toArray();
		return rows.map((row) => ({ ...JSON.parse(row.card), id: row.id, name: row.name }));
	}

	// Whether the game holding `id` (its secret's hash `owner`) may speak for it: '' when it may, else 'not yours'
	// (no card up under `id` from this game).
	owns(id, owner) {
		const held = this.ctx.storage.sql.exec('SELECT owner FROM players WHERE id = ?', id).toArray()[0];
		return held && held.owner === owner ? '' : 'not yours';
	}

	// `id` blocks `player` (`on`), or lifts it. '' when done, else 'not yours'.
	block(id, owner, player, on) {
		const refused = this.owns(id, owner);
		if (refused) return refused;
		const sql = this.ctx.storage.sql;
		if (on) {
			sql.exec('INSERT OR IGNORE INTO blocks (from_id, to_id) VALUES (?, ?)', id, player);
			sql.exec('DELETE FROM invites WHERE to_id = ? AND from_id = ?', id, player);
		} else {
			sql.exec('DELETE FROM blocks WHERE from_id = ? AND to_id = ?', id, player);
		}
		return '';
	}

	// `id` reports `player`'s card (one report per reporter counts). At REPORTS_TO_HIDE reporters the card is hidden
	// until a review. '' when taken, else 'not yours' or 'no player'.
	report(id, owner, player) {
		const refused = this.owns(id, owner);
		if (refused) return refused;
		const sql = this.ctx.storage.sql;
		if (sql.exec('SELECT id FROM players WHERE id = ?', player).toArray().length === 0) return 'no player';
		sql.exec('INSERT OR IGNORE INTO reports (player, from_id, at) VALUES (?, ?, ?)', player, id, Date.now());
		const count = sql.exec('SELECT COUNT(*) AS n FROM reports WHERE player = ?', player).toArray()[0].n;
		if (count >= REPORTS_TO_HIDE) sql.exec('INSERT OR IGNORE INTO hidden (id, why, at) VALUES (?, ?, ?)', player, 'reports', Date.now());
		return '';
	}

	// Every reported or hidden card for a reviewer, most reported first: {id, name, reports, hidden ('' | 'reports' |
	// 'banned')}.
	reports() {
		return this.ctx.storage.sql.exec(`SELECT players.id, players.name, COUNT(reports.from_id) AS reports, COALESCE(hidden.why, '') AS hidden
			FROM players LEFT JOIN reports ON reports.player = players.id LEFT JOIN hidden ON hidden.id = players.id
			WHERE reports.player IS NOT NULL OR hidden.id IS NOT NULL GROUP BY players.id ORDER BY reports DESC LIMIT 200`).toArray();
	}

	// A reviewer's verdict on `player`: 'clear' shows the card again and forgets its reports; 'ban' hides it for good.
	review(player, verdict) {
		const sql = this.ctx.storage.sql;
		sql.exec('DELETE FROM reports WHERE player = ?', player);
		if (verdict === 'clear') sql.exec('DELETE FROM hidden WHERE id = ?', player);
		else sql.exec(`INSERT INTO hidden (id, why, at) VALUES (?, 'banned', ?) ON CONFLICT (id) DO UPDATE SET why = 'banned', at = excluded.at`, player, Date.now());
	}
}

// A room of two seats. A game that asks for it (seats=1) gets a secret token with its seat; when its connection drops
// without a goodbye the seat is held, and a connection that shows the token (as=back, then {"seat": token} as its first
// message, never in the address) takes it back. Nobody else can: a FearFlip ID is public, so it proves nothing. The host
// (as=make) leaving closes the room. Each seat has a number no other seat in the room ever had, and notices carry it, so
// a late one is never about the next player.
//
// The seats and deadlines live in storage, since a sleeping room keeps no memory; `cache` spares a read per message. A
// connection's id is its tag (to find its socket) and in its attachment (a closed socket may have no tags). One alarm runs the soonest deadline. Pings are answered
// without waking the room.
export class Room extends DurableObject {
	constructor(ctx, env) {
		super(ctx, env);
		this.cache = null;
		ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair('ping', 'pong'));
	}

	async fetch(request) {
		const url = new URL(request.url);
		const as = url.searchParams.get('as');
		const given = url.searchParams.get('id') ?? '';
		const id = ID.test(given) ? given : '';
		const keeps = url.searchParams.get('seats') === '1';
		await this.settled();
		const now = Date.now();
		const [client, socket] = Object.values(new WebSocketPair());
		const answer = new Response(null, { status: 101, webSocket: client });
		if (as === 'back') {
			const waiting = this.ctx.getWebSockets().filter((ws) => this.pending(ws)).length;
			const why = this.seats().length === 0 ? REFUSALS.closed : waiting >= MAX_PENDING ? REFUSALS.full : null;
			if (why) return this.turnAway(socket, why, answer);
			this.accept(socket, crypto.randomUUID(), now + PENDING_MS);
			await this.schedule();
			return answer;
		}
		if (!this.playing()) this.freeStale(id, now);
		const seats = this.seats();
		const refused = refusal(seats.map((seat) => seat.id), as, id, this.playing());
		if (refused) return this.turnAway(socket, refused, answer);
		const seat = this.sit({ id, keeps, host: as === 'make' });
		// Hibernation: a room waiting for a friend costs nothing.
		this.accept(socket, seat.conn);
		if (keeps) socket.send(JSON.stringify({ seat: seat.token, n: seat.n }));
		for (const other of seats) {
			this.notify(other, 'joined', seat);
			this.notify(seat, 'joined', other);
		}
		await this.stir(now);
		return answer;
	}

	turnAway(socket, why, answer) {
		socket.accept();
		socket.send(JSON.stringify({ error: why.error }));
		socket.close(why.code, why.error);
		return answer;
	}

	async webSocketMessage(ws, message) {
		const conn = this.conn(ws);
		if (this.pending(ws)) return this.takeBack(ws, conn, message);
		const seat = this.seats().find((one) => one.conn === conn);
		if (!seat) return; // its seat is gone: what it sent before it heard counts for nothing
		const size = typeof message === 'string' ? message.length : message.byteLength;
		const second = Math.floor(Date.now() / 1000);
		const meter = ws.deserializeAttachment();
		meter.count = meter.second === second ? meter.count + 1 : 1;
		meter.second = second;
		ws.serializeAttachment(meter);
		if (size > MAX_BYTES || meter.count > MAX_PER_SECOND) {
			const [code, reason] = size > MAX_BYTES ? [4002, 'too big'] : [4003, 'too fast'];
			shut(ws, code, reason);
			return this.leave(seat);
		}
		if (typeof message === 'string') return this.heard(seat, message);
		for (const other of this.seats()) if (other.n !== seat.n) this.socket(other)?.send(message);
	}

	// `code` 1000 and 1001 are goodbyes (the game left, the page closed); anything else is a connection that dropped.
	async webSocketClose(ws, code) {
		shut(ws, 1000, 'bye'); // the goodbye's answer, if it has none yet
		const seat = this.seats().find((one) => one.conn === this.conn(ws));
		if (!seat) return; // replaced, turned away, or its seat already went: nobody hears it twice
		if (!seat.keeps || code === 1000 || code === 1001) await this.leave(seat);
		else await this.away(seat);
	}

	async webSocketError(ws) {
		await this.webSocketClose(ws, 1006);
	}

	// The deadlines that have passed, each checked: an alarm may come early or twice.
	async alarm() {
		const now = Date.now();
		for (const ws of this.ctx.getWebSockets()) {
			const until = this.pending(ws);
			if (until && until <= now) this.refuse(ws);
		}
		if (this.seats().length && this.room().idle <= now) return this.close(CLOSED.idle);
		for (const seat of this.seats().filter((one) => one.until > 0 && one.until <= now)) {
			if (seat.host) return this.close(CLOSED.lost);
			await this.leave(seat);
		}
		await this.schedule();
	}

	// --- Seats ---------------------------------------------------------------------------------------------------

	// [{n, conn ('' while held), token ('' for an older game), id, host, keeps, until (0 while connected)}]
	seats() {
		return this.load().seats;
	}

	// {next (the next seat's number), playing, idle (when the room ends if nothing happens)}
	room() {
		return this.load().room;
	}

	playing() {
		return this.room().playing === 1;
	}

	// A room nobody ever sat in, or that closed, has no tables: asking about one stores nothing.
	load() {
		if (this.cache) return this.cache;
		const sql = this.ctx.storage.sql;
		const made = sql.exec("SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'seats'").toArray().length > 0;
		this.cache = made
			? { seats: sql.exec('SELECT * FROM seats ORDER BY n').toArray(), room: sql.exec('SELECT * FROM room').one() }
			: { seats: [], room: { next: 1, playing: 0, idle: 0 } };
		return this.cache;
	}

	write(query, ...values) {
		this.ctx.storage.sql.exec(query, ...values);
		this.cache = null;
	}

	sit({ id, keeps, host }) {
		const sql = this.ctx.storage.sql;
		sql.exec(`CREATE TABLE IF NOT EXISTS seats (n INTEGER PRIMARY KEY, conn TEXT NOT NULL, token TEXT NOT NULL, id TEXT NOT NULL,
				host INTEGER NOT NULL, keeps INTEGER NOT NULL, until INTEGER NOT NULL);
			CREATE TABLE IF NOT EXISTS room (next INTEGER NOT NULL, playing INTEGER NOT NULL, idle INTEGER NOT NULL);
			INSERT INTO room (next, playing, idle) SELECT 1, 0, 0 WHERE NOT EXISTS (SELECT 1 FROM room)`);
		this.cache = null;
		const n = this.room().next;
		const seat = { n, conn: crypto.randomUUID(), token: keeps ? newToken() : '', id, host: host ? 1 : 0, keeps: keeps ? 1 : 0, until: 0 };
		this.write('INSERT INTO seats (n, conn, token, id, host, keeps, until) VALUES (?, ?, ?, ?, ?, ?, 0)',
			n, seat.conn, seat.token, id, seat.host, seat.keeps);
		this.write('UPDATE room SET next = ?', n + 1);
		return seat;
	}

	// A connection that came for a seat shows its token: the seat is its again, and the one it had before goes quietly.
	async takeBack(ws, conn, message) {
		const token = typeof message === 'string' && message.length <= MAX_BYTES ? parse(message)?.seat : null;
		const seat = typeof token === 'string' && token ? this.seats().find((one) => one.token === token) : null;
		if (!seat) return this.refuse(ws);
		const old = this.socket(seat);
		this.write('UPDATE seats SET conn = ?, until = 0 WHERE n = ?', conn, seat.n);
		ws.serializeAttachment({ conn, second: 0, count: 0, pending: 0 });
		if (old) shut(old, CLOSED.replaced.code, CLOSED.replaced.reason);
		const mine = this.seats().find((one) => one.n === seat.n);
		const other = this.seats().find((one) => one.n !== seat.n);
		ws.send(JSON.stringify({ seat: token, n: seat.n, back: true, peer: other ? { n: other.n, away: other.conn === '' } : null }));
		if (other) this.notify(other, 'back', mine);
		await this.schedule();
	}

	refuse(ws) {
		ws.serializeAttachment({ ...ws.deserializeAttachment(), pending: 0 });
		try {
			ws.send(JSON.stringify({ error: REFUSALS.seat.error }));
		} catch {
			// already closing
		}
		shut(ws, REFUSALS.seat.code, REFUSALS.seat.error);
	}

	// `seat`'s player is gone for good. The host's going closes the room.
	async leave(seat) {
		if (seat.host) return this.close(CLOSED.host);
		this.write('DELETE FROM seats WHERE n = ?', seat.n);
		if (this.seats().length === 0) return this.wipe();
		for (const other of this.seats()) this.notify(other, 'left', seat);
		await this.stir(Date.now());
	}

	// `seat`'s connection dropped: the seat waits for its token.
	async away(seat) {
		const alone = this.seats().length === 1;
		const hold = this.playing() ? HOLD_MATCH_MS : alone ? HOLD_ALONE_MS : HOLD_MS;
		this.write("UPDATE seats SET conn = '', until = ? WHERE n = ?", Date.now() + hold, seat.n);
		for (const other of this.seats()) if (other.n !== seat.n) this.notify(other, 'away', seat);
		await this.schedule();
	}

	// Someone is at the door: a guest who went silent gives up their seat, when the room is full or it's them coming back
	// in a new game. Never the host: a hidden browser tab or a phone showing another app sends no pings, and that's how a
	// host sends the code.
	freeStale(id, now) {
		const seats = this.seats();
		for (const seat of seats) {
			const ws = this.socket(seat);
			if (seat.host || !seat.keeps || !ws || !staleSince(this.pingedAt(ws), now)) continue;
			if (seats.length < PLAYERS && !(id && seat.id === id)) continue;
			this.write('DELETE FROM seats WHERE n = ?', seat.n);
			shut(ws, CLOSED.replaced.code, CLOSED.replaced.reason);
			for (const other of this.seats()) this.notify(other, 'left', seat);
		}
	}

	async close(why) {
		for (const ws of this.ctx.getWebSockets()) shut(ws, why.code, why.reason);
		await this.wipe();
	}

	// Nothing of a room outlives it: its tables and alarm go (deleteAll takes both).
	async wipe() {
		this.cache = null;
		await this.ctx.storage.deleteAll();
		this.cache = null;
	}

	// --- Connections ---------------------------------------------------------------------------------------------

	accept(socket, conn, pending = 0) {
		this.ctx.acceptWebSocket(socket, [conn]);
		socket.serializeAttachment({ conn, second: 0, count: 0, pending });
	}

	conn(ws) {
		return ws.deserializeAttachment()?.conn ?? '';
	}

	// A player can see their connection close before the room hears of it, and someone else be at the door by then: the
	// room hears first. One whose close never comes (the object restarted) dropped without a goodbye.
	async settled() {
		const lost = () => this.seats().filter((seat) => seat.conn && !this.socket(seat));
		for (let tries = 0; tries < SETTLE_TRIES && lost().length; tries++) await scheduler.wait(SETTLE_MS);
		for (const seat of lost()) await (seat.keeps ? this.away(seat) : this.leave(seat));
	}

	socket(seat) {
		if (!seat.conn) return null;
		return this.ctx.getWebSockets(seat.conn).find((ws) => ws.readyState === WebSocket.OPEN) ?? null;
	}

	// When a connection that still has to show a token runs out of time (0: it doesn't have to).
	pending(ws) {
		return ws.deserializeAttachment()?.pending ?? 0;
	}

	pingedAt(ws) {
		return this.ctx.getWebSocketAutoResponseTimestamp(ws);
	}

	// Tells `seat`'s player about `about`'s: joined, left, away or back. An older game knows only the first two.
	notify(seat, peer, about) {
		const ws = this.socket(seat);
		if (!ws || (!seat.keeps && (peer === 'away' || peer === 'back'))) return;
		const notice = seat.keeps ? { peer, n: about.n } : { peer };
		if (seat.keeps && peer === 'joined' && about.conn === '') notice.away = true;
		ws.send(JSON.stringify(notice));
	}

	// Text is for the room, never passed on. {"log": {...}} goes to the dashboard's logs (result, seconds, mode, ...);
	// the host's {"match": true|false} says a match is on (a shorter hold, nobody new) or over.
	async heard(seat, text) {
		const line = parse(text);
		if (line && typeof line.log === 'object' && line.log !== null) console.log(JSON.stringify({ room: this.ctx.id.name, ...line.log }));
		if (seat.host && typeof line?.match === 'boolean') {
			this.write('UPDATE room SET playing = ?', line.match ? 1 : 0);
			await this.stir(Date.now());
		}
	}

	// Something happened: the room's time starts again.
	async stir(now) {
		const idle = this.playing() ? MATCH_MS : this.seats().length >= PLAYERS ? TOGETHER_MS : ALONE_MS;
		this.write('UPDATE room SET idle = ?', now + idle);
		await this.schedule();
	}

	async schedule() {
		if (this.seats().length === 0) return;
		const times = [this.room().idle, ...this.seats().map((seat) => seat.until), ...this.ctx.getWebSockets().map((ws) => this.pending(ws))];
		await this.ctx.storage.setAlarm(Math.min(...times.filter((time) => time > 0)));
	}
}

const SETTLE_TRIES = 10;
const SETTLE_MS = 30;

function newToken() {
	return [...crypto.getRandomValues(new Uint8Array(16))].map((byte) => byte.toString(16).padStart(2, '0')).join('');
}

function parse(text) {
	try {
		return JSON.parse(text);
	} catch {
		return null;
	}
}

function shut(ws, code, reason) {
	try {
		ws.close(code, reason);
	} catch {
		// already closing
	}
}
