import { evictDurableObject, runDurableObjectAlarm, runInDurableObject } from 'cloudflare:test';
import { env } from 'cloudflare:workers';
import { afterEach, describe, expect, it } from 'vitest';
import worker from '../src/index.js';
import { ALONE_MS, CLOSED, HOLD_ALONE_MS, HOLD_MATCH_MS, HOLD_MS, MATCH_MS, MAX_PENDING, TOGETHER_MS, staleSince } from '../src/rules.js';

// plans/18: seats. A game that asks for them (seats=1) gets a secret token, keeps its seat through a dropped connection
// and comes back with the token; the host leaving closes the room; every room has a deadline.

const opened = [];

// next() gives what arrives in order: notices and closes as objects, the game's bytes as arrays.
async function join(code, as, id, extra = '&seats=1') {
	const response = await worker.fetch(new Request(`http://relay/room/${code}?as=${as}&id=${id}${extra}`, { headers: { Upgrade: 'websocket' } }), env);
	const ws = response.webSocket;
	const inbox = [];
	let wake = null;
	ws.binaryType = 'arraybuffer';
	ws.accept();
	const push = (what) => {
		inbox.push(what);
		wake?.();
	};
	const read = (data) => {
		if (typeof data !== 'string') return [...new Uint8Array(data)];
		return data === 'pong' ? 'pong' : JSON.parse(data);
	};
	ws.addEventListener('message', (event) => push(read(event.data)));
	ws.addEventListener('close', (event) => push({ close: event.code }));
	opened.push(ws);
	const next = async () => {
		while (inbox.length === 0) await new Promise((resolve) => (wake = resolve));
		return inbox.shift();
	};
	return { ws, next, inbox };
}

async function back(code, token, id = 'FF-999999') {
	const player = await join(code, 'back', id);
	player.ws.send(JSON.stringify({ seat: token }));
	return player;
}

const stub = (code) => env.ROOMS.getByName(code);
const seats = (code) => runInDurableObject(stub(code), (_room, state) => state.storage.sql.exec('SELECT * FROM seats ORDER BY n').toArray());
const run = (code, sql, ...args) =>
	runInDurableObject(stub(code), (room, state) => {
		state.storage.sql.exec(sql, ...args);
		room.cache = null;
	});
// Seat `n`'s connection drops without a goodbye (what a lost network looks like to the room).
const drop = (code, n) =>
	runInDurableObject(stub(code), async (room, state) => {
		const seat = state.storage.sql.exec('SELECT conn FROM seats WHERE n = ?', n).one();
		await room.webSocketClose(state.getWebSockets(seat.conn)[0], 1006, '', false);
	});
const settle = () => new Promise((resolve) => setTimeout(resolve, 60));

// A host and a guest in `code`, their first notices read.
async function pair(code) {
	const host = await join(code, 'make', 'FF-100001');
	const hostSeat = await host.next();
	const guest = await join(code, 'join', 'FF-100002');
	const guestSeat = await guest.next();
	expect(await host.next()).toEqual({ peer: 'joined', n: guestSeat.n });
	expect(await guest.next()).toEqual({ peer: 'joined', n: hostSeat.n });
	return { host, guest, hostSeat, guestSeat };
}

afterEach(() => {
	for (const ws of opened.splice(0)) {
		try {
			ws.close(1000, 'done');
		} catch {
			// already closed
		}
	}
});

describe('a seat', () => {
	it('is a secret of its own for each player, numbered, and only for a game that asks', async () => {
		const { hostSeat, guestSeat } = await pair('SEATA');
		expect(hostSeat.seat).toMatch(/^[0-9a-f]{32}$/);
		expect(guestSeat.seat).toMatch(/^[0-9a-f]{32}$/);
		expect(guestSeat.seat).not.toBe(hostSeat.seat);
		expect(guestSeat.n).not.toBe(hostSeat.n);
		const older = await join('SEATB', 'make', 'FF-100003', '');
		const friend = await join('SEATB', 'join', 'FF-100004', '');
		expect(await older.next()).toEqual({ peer: 'joined' });
		expect(await friend.next()).toEqual({ peer: 'joined' });
	});

	it('is held when its connection drops, and its token takes it back (B4)', async () => {
		const { host, guest, hostSeat, guestSeat } = await pair('HELDA');
		await drop('HELDA', guestSeat.n);
		expect(await host.next()).toEqual({ peer: 'away', n: guestSeat.n });
		const [, held] = await seats('HELDA');
		expect(held.conn).toBe('');
		expect(held.until).toBeGreaterThan(Date.now() + HOLD_MS - 5000);
		expect(held.until).toBeLessThanOrEqual(Date.now() + HOLD_MS);
		const again = await back('HELDA', guestSeat.seat);
		expect(await again.next()).toEqual({ seat: guestSeat.seat, n: guestSeat.n, back: true, peer: { n: hostSeat.n, away: false } });
		expect(await host.next()).toEqual({ peer: 'back', n: guestSeat.n });
		again.ws.send(new Uint8Array([4, 2]));
		expect(await host.next()).toEqual([4, 2]);
		host.ws.send(new Uint8Array([7]));
		expect(await again.next()).toEqual([7]);
		expect(guest.inbox.filter((got) => Array.isArray(got))).toEqual([]); // the old connection hears nothing
	});

	it('can be taken back while the old connection still looks alive, which then says nothing', async () => {
		const { host, guest, hostSeat, guestSeat } = await pair('ALYVE');
		const again = await back('ALYVE', guestSeat.seat);
		expect((await again.next()).back).toBe(true);
		expect(await host.next()).toEqual({ peer: 'back', n: guestSeat.n });
		expect(await guest.next()).toEqual({ close: CLOSED.replaced.code });
		await settle();
		expect(host.inbox).toEqual([]); // no "left" for the replaced one
		const hostAgain = await back('ALYVE', hostSeat.seat);
		expect((await hostAgain.next()).n).toBe(hostSeat.n);
		expect(await again.next()).toEqual({ peer: 'back', n: hostSeat.n });
		await settle();
		expect((await seats('ALYVE')).length).toBe(2); // the room never closed behind the replaced host
	});

	it("can't be taken with a wrong token, another room's, or a FearFlip ID", async () => {
		const { host, guestSeat } = await pair('TAKEA');
		const other = await pair('TAKEB');
		for (const token of ['', 'f'.repeat(32), other.guestSeat.seat, 'FF-100002', 5, null]) {
			const thief = await back('TAKEA', token, 'FF-100002');
			expect(await thief.next()).toEqual({ error: 'seat' });
			expect(await thief.next()).toEqual({ close: 4010 });
		}
		const byId = await join('TAKEA', 'join', 'FF-100002');
		expect(await byId.next()).toEqual({ error: 'full' });
		await drop('TAKEA', guestSeat.n);
		expect(await host.next()).toEqual({ peer: 'away', n: guestSeat.n });
		const heldById = await join('TAKEA', 'join', 'FF-100002');
		expect(await heldById.next()).toEqual({ error: 'full' }); // held for its token, not its ID
	});

	it('hears nothing and counts for nothing until its token checks out', async () => {
		const { host, guest } = await pair('QUYET');
		const waiting = await join('QUYET', 'back', 'FF-100009');
		host.ws.send(new Uint8Array([1]));
		expect(await guest.next()).toEqual([1]);
		await settle();
		expect(waiting.inbox).toEqual([]);
		waiting.ws.send(new Uint8Array([9])); // not a token
		expect(await waiting.next()).toEqual({ error: 'seat' });
		await settle();
		expect(guest.inbox).toEqual([]);
		expect(host.inbox).toEqual([]);
	});

	it('lets only a few wait to prove themselves, and not for long', async () => {
		await pair('CRWDS');
		const waiting = [];
		for (let i = 0; i < MAX_PENDING; i++) waiting.push(await join('CRWDS', 'back', 'FF-100010'));
		const extra = await join('CRWDS', 'back', 'FF-100011');
		expect(await extra.next()).toEqual({ error: 'full' });
		await runInDurableObject(stub('CRWDS'), (_room, state) => {
			for (const ws of state.getWebSockets()) {
				const info = ws.deserializeAttachment();
				if (info?.pending) ws.serializeAttachment({ ...info, pending: 1 });
			}
		});
		expect(await runDurableObjectAlarm(stub('CRWDS'))).toBe(true);
		for (const one of waiting) {
			expect(await one.next()).toEqual({ error: 'seat' });
			expect(await one.next()).toEqual({ close: 4010 });
		}
	});

	it('has no room to come back to once it closed', async () => {
		const { guestSeat, host, guest } = await pair('GQNEE');
		host.ws.close(1000, 'bye');
		expect(await guest.next()).toEqual({ close: CLOSED.host.code });
		const late = await back('GQNEE', guestSeat.seat);
		expect(await late.next()).toEqual({ error: 'closed' });
	});
});

describe('leaving', () => {
	it('closes the room when the host goes, for everyone (B6)', async () => {
		const { host, guest } = await pair('HQSTA');
		host.ws.close(1000, 'bye');
		expect(await guest.next()).toEqual({ close: CLOSED.host.code });
		const stranger = await join('HQSTA', 'join', 'FF-100005');
		expect(await stranger.next()).toEqual({ error: 'closed' });
	});

	it("frees a guest's seat at once, and the host keeps the room", async () => {
		const { host, guest, guestSeat } = await pair('GUEST');
		guest.ws.close(1000, 'bye');
		expect(await host.next()).toEqual({ peer: 'left', n: guestSeat.n });
		const next = await join('GUEST', 'join', 'FF-100006');
		const seat = await next.next();
		expect(seat.n).not.toBe(guestSeat.n); // a late notice about the first guest can't be about this one
		expect(await host.next()).toEqual({ peer: 'joined', n: seat.n });
	});

	it('tells the other player once, however a player goes (B5)', async () => {
		const { host, guest, guestSeat } = await pair('FLQQD');
		await runInDurableObject(stub('FLQQD'), (_room, state) => {
			for (const ws of state.getWebSockets()) ws.serializeAttachment({ ...ws.deserializeAttachment(), left: 3, at: Date.now() });
		});
		for (let i = 0; i < 250; i++) guest.ws.send(new Uint8Array([i]));
		let got;
		do got = await host.next();
		while (Array.isArray(got));
		expect(got).toEqual({ peer: 'left', n: guestSeat.n });
		for (let i = 0; i < 5; i++) await settle();
		expect(host.inbox).toEqual([]); // once, and nothing of the flood after it
		expect((await seats('FLQQD')).length).toBe(1); // no seat held for a flooder
	});
});

describe('the deadlines', () => {
	it("frees a held guest's seat, and closes the room behind a lost host", async () => {
		const a = await pair('LATEA');
		await drop('LATEA', a.guestSeat.n);
		expect(await a.host.next()).toEqual({ peer: 'away', n: a.guestSeat.n });
		await run('LATEA', 'UPDATE seats SET until = 1 WHERE n = ?', a.guestSeat.n);
		expect(await runDurableObjectAlarm(stub('LATEA'))).toBe(true);
		expect(await a.host.next()).toEqual({ peer: 'left', n: a.guestSeat.n });
		const late = await back('LATEA', a.guestSeat.seat);
		expect(await late.next()).toEqual({ error: 'seat' });

		const b = await pair('LATEB');
		await drop('LATEB', b.hostSeat.n);
		expect(await b.guest.next()).toEqual({ peer: 'away', n: b.hostSeat.n });
		await run('LATEB', 'UPDATE seats SET until = 1 WHERE n = ?', b.hostSeat.n);
		await runDurableObjectAlarm(stub('LATEB'));
		expect(await b.guest.next()).toEqual({ close: CLOSED.lost.code });
	});

	it('does nothing early', async () => {
		const { host, guestSeat } = await pair('EARLY');
		await drop('EARLY', guestSeat.n);
		await host.next();
		await runDurableObjectAlarm(stub('EARLY'));
		await settle();
		expect(host.inbox).toEqual([]);
		expect((await seats('EARLY')).length).toBe(2);
		expect(await runInDurableObject(stub('EARLY'), (_room, state) => state.storage.getAlarm())).toBeGreaterThan(Date.now());
	});

	it('holds a host who is alone longer: they may be sending the code from another app', async () => {
		const host = await join('ALQNE', 'make', 'FF-100020');
		const { n, seat } = await host.next();
		await drop('ALQNE', n);
		expect((await seats('ALQNE'))[0].until).toBeGreaterThan(Date.now() + HOLD_ALONE_MS - 5000);
		const guest = await join('ALQNE', 'join', 'FF-100021'); // a friend can come in meanwhile, told the host is away
		const mine = await guest.next();
		expect(await guest.next()).toEqual({ peer: 'joined', n, away: true });
		const again = await back('ALQNE', seat);
		expect(await again.next()).toEqual({ seat, n, back: true, peer: { n: mine.n, away: false } });
		expect(await guest.next()).toEqual({ peer: 'back', n });
	});

	it('gives a room 15 minutes alone, 10 together, an hour in a match', async () => {
		const idle = (code) =>
			runInDurableObject(stub(code), (_room, state) => state.storage.sql.exec('SELECT idle FROM room').one().idle - Date.now());
		const near = (ms, want) => {
			expect(ms).toBeLessThanOrEqual(want);
			expect(ms).toBeGreaterThan(want - 5000);
		};
		const host = await join('CLQCK', 'make', 'FF-100030');
		await host.next();
		near(await idle('CLQCK'), ALONE_MS);
		const guest = await join('CLQCK', 'join', 'FF-100031');
		await guest.next();
		near(await idle('CLQCK'), TOGETHER_MS);
		guest.ws.send(JSON.stringify({ match: true })); // only the host says
		await settle();
		near(await idle('CLQCK'), TOGETHER_MS);
		host.ws.send(JSON.stringify({ match: true }));
		await settle();
		near(await idle('CLQCK'), MATCH_MS);
		host.ws.send(JSON.stringify({ match: false }));
		await settle();
		near(await idle('CLQCK'), TOGETHER_MS);
		await run('CLQCK', 'UPDATE room SET idle = 1');
		await runDurableObjectAlarm(stub('CLQCK'));
		expect((await host.next()).peer).toBe('joined');
		expect(await host.next()).toEqual({ close: CLOSED.idle.code });
	});

	it('holds a seat for 10 seconds in a match, and lets nobody else in', async () => {
		const { host, guestSeat } = await pair('MATCH');
		host.ws.send(JSON.stringify({ match: true }));
		await settle();
		await drop('MATCH', guestSeat.n);
		await host.next();
		const [, held] = await seats('MATCH');
		expect(held.until).toBeLessThanOrEqual(Date.now() + HOLD_MATCH_MS);
		const again = await back('MATCH', guestSeat.seat);
		await again.next();
		await host.next();
		again.ws.close(1000, 'bye');
		expect(await host.next()).toEqual({ peer: 'left', n: guestSeat.n });
		const stranger = await join('MATCH', 'join', 'FF-100040');
		expect(await stranger.next()).toEqual({ error: 'full' });
	});

	it('leaves nothing stored once a room closed', async () => {
		const { host, guest } = await pair('CLEAN');
		host.ws.close(1000, 'bye');
		await guest.next();
		await settle();
		const left = await runInDurableObject(stub('CLEAN'), async (_room, state) => ({
			tables: state.storage.sql.exec("SELECT name FROM sqlite_master WHERE name IN ('seats', 'room')").toArray().length,
			alarm: await state.storage.getAlarm(),
		}));
		expect(left).toEqual({ tables: 0, alarm: null });
	});
});

describe('a sleeping room', () => {
	it('wakes up knowing its seats, and answers pings in its sleep', async () => {
		const { host, guest, hostSeat, guestSeat } = await pair('SLEEP');
		await evictDurableObject(stub('SLEEP'));
		host.ws.send('ping');
		expect(await host.next()).toBe('pong');
		host.ws.send(new Uint8Array([5]));
		expect(await guest.next()).toEqual([5]);
		await evictDurableObject(stub('SLEEP'));
		const again = await back('SLEEP', guestSeat.seat);
		expect((await again.next()).peer).toEqual({ n: hostSeat.n, away: false });
		expect(await host.next()).toEqual({ peer: 'back', n: guestSeat.n });
		await evictDurableObject(stub('SLEEP'));
		again.ws.close(1000, 'bye');
		expect(await host.next()).toEqual({ peer: 'left', n: guestSeat.n });
	});

	it("gives up a silent guest's seat to the next one in, never the host's, never one that doesn't ping", async () => {
		const now = Date.now();
		expect(staleSince(null, now)).toBe(false); // never pinged: an older game
		expect(staleSince(new Date(now - 5000), now)).toBe(false);
		expect(staleSince(new Date(now - 31000), now)).toBe(true);
		const { host, guest, hostSeat, guestSeat } = await pair('STALE');
		const quiet = await join('STALE', 'join', 'FF-100050');
		expect(await quiet.next()).toEqual({ error: 'full' }); // nobody pinged, so nobody is stale
		await runInDurableObject(stub('STALE'), (room) => {
			room.pingedAt = () => new Date(Date.now() - 31000); // both silent: the host's phone shows another app
		});
		const next = await join('STALE', 'join', 'FF-100051');
		const seat = await next.next();
		expect(await guest.next()).toEqual({ close: CLOSED.replaced.code });
		expect(await next.next()).toEqual({ peer: 'joined', n: hostSeat.n });
		expect(await host.next()).toEqual({ peer: 'left', n: guestSeat.n });
		expect(await host.next()).toEqual({ peer: 'joined', n: seat.n });
	});
});

describe('older games', () => {
	it("play with newer ones: no tokens for them, no notices they don't know", async () => {
		const older = await join('MXEDA', 'make', 'FF-100060', '');
		const newer = await join('MXEDA', 'join', 'FF-100061');
		const seat = await newer.next();
		expect(await older.next()).toEqual({ peer: 'joined' });
		expect((await newer.next()).peer).toBe('joined');
		await drop('MXEDA', seat.n);
		await settle();
		expect(older.inbox).toEqual([]); // "away" means nothing to it
		await run('MXEDA', 'UPDATE seats SET until = 1 WHERE n = ?', seat.n);
		await runDurableObjectAlarm(stub('MXEDA'));
		expect(await older.next()).toEqual({ peer: 'left' });
		const last = await join('MXEDA', 'join', 'FF-100062');
		await last.next();
		await last.next();
		const [host] = await seats('MXEDA');
		await drop('MXEDA', host.n); // an older game can't come back: its room closes at once
		expect(await last.next()).toEqual({ close: CLOSED.host.code });
	});
});

describe('withdrawn invites (B9)', () => {
	const post = (path, body) => worker.fetch(new Request(`http://relay${path}`, { method: 'POST', body: JSON.stringify(body) }), env);
	const KEYS = { 'FF-700001': 'a1'.repeat(16), 'FF-700002': 'b2'.repeat(16), 'FF-700003': 'c3'.repeat(16) };
	const invites = async (id) => {
		const answer = await (await post('/here', { id, secret: KEYS[id], friends: [] })).json();
		return answer.invites.map((one) => `${one.id} ${one.room}`).sort();
	};

	it("takes back only the sender's own, and only for that room", async () => {
		for (const id of Object.keys(KEYS)) await post('/player', { id, secret: KEYS[id], name: 'Ash', card: { level: 1 } });
		await post('/invite', { id: 'FF-700001', secret: KEYS['FF-700001'], to: 'FF-700003', room: 'ABCDE' });
		await post('/invite', { id: 'FF-700002', secret: KEYS['FF-700002'], to: 'FF-700003', room: 'ABCDE' });
		const take = async (key, room) => (await post('/uninvite', { id: 'FF-700001', secret: KEYS[key], room })).status;
		expect(await take('FF-700002', 'ABCDE')).toBe(403);
		expect(await take('FF-700001', 'FGHJK')).toBe(200);
		expect(await invites('FF-700003')).toEqual(['FF-700001 ABCDE', 'FF-700002 ABCDE']);
		expect(await take('FF-700001', 'ABCDE')).toBe(200);
		expect(await invites('FF-700003')).toEqual(['FF-700002 ABCDE']);
		expect(await take('FF-700001', 'nope')).toBe(400);
	});
});
