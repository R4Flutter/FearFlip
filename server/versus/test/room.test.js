import { runInDurableObject } from 'cloudflare:test';
import { env } from 'cloudflare:workers';
import { afterEach, describe, expect, it } from 'vitest';
import worker from '../src/index.js';
import { MAX_BURST, MAX_BYTES, MAX_PER_SECOND, allowance, originAllowed } from '../src/rules.js';

const opened = [];

// One player's socket into room `code`: `next()` waits for what arrives (a string, an ArrayBuffer, or {close: code}).
async function join(code, headers = {}) {
	const response = await worker.fetch(new Request(`http://relay/room/${code}`, { headers: { Upgrade: 'websocket', ...headers } }), env);
	const ws = response.webSocket;
	if (!ws) return { status: response.status };
	const inbox = [];
	let wake = null;
	ws.binaryType = 'arraybuffer'; // the runtime's default is Blob
	ws.accept();
	ws.addEventListener('message', (event) => {
		inbox.push(event.data);
		wake?.();
	});
	ws.addEventListener('close', (event) => {
		inbox.push({ close: event.code });
		wake?.();
	});
	opened.push(ws);
	const next = async () => {
		while (inbox.length === 0) await new Promise((resolve) => (wake = resolve));
		return inbox.shift();
	};
	return { ws, next, status: response.status };
}

const notice = (data) => JSON.parse(data);
const bytes = (data) => [...new Uint8Array(data)];

afterEach(() => {
	for (const ws of opened.splice(0)) {
		try {
			ws.close(1000, 'done');
		} catch {
			// already closed by the room
		}
	}
});

describe('a room', () => {
	it('tells both players when the second one arrives, then passes binary messages both ways', async () => {
		const a = await join('ABCDE');
		const b = await join('ABCDE');
		expect(a.status).toBe(101);
		expect(notice(await a.next())).toEqual({ peer: 'joined' });
		expect(notice(await b.next())).toEqual({ peer: 'joined' });
		a.ws.send(new Uint8Array([1, 2, 3]));
		expect(bytes(await b.next())).toEqual([1, 2, 3]);
		b.ws.send(new Uint8Array([9]));
		expect(bytes(await a.next())).toEqual([9]);
	});

	it('keeps rooms apart', async () => {
		const a = await join('AAAAA');
		const c = await join('CCCCC');
		const b = await join('AAAAA');
		await a.next();
		await b.next();
		const d = await join('CCCCC');
		await c.next();
		await d.next();
		a.ws.send(new Uint8Array([7]));
		c.ws.send(new Uint8Array([8]));
		expect(bytes(await b.next())).toEqual([7]);
		expect(bytes(await d.next())).toEqual([8]);
	});

	it('turns a third player away', async () => {
		const a = await join('FULLR');
		const b = await join('FULLR');
		await a.next();
		await b.next();
		const c = await join('FULLR');
		expect(notice(await c.next())).toEqual({ error: 'full' });
		expect(await c.next()).toEqual({ close: 4001 });
	});

	// User, 24 Nov 2026: "people can create and join in their game only". A room knows who made it and who came.
	it('turns away your own profile: nobody plays themselves', async () => {
		const a = await join('SELFA?as=make&id=FF-100001');
		const b = await join('SELFA?as=join&id=FF-100001');
		expect(notice(await b.next())).toEqual({ error: 'self' });
		expect(await b.next()).toEqual({ close: 4006 });
		const c = await join('SELFA?as=join&id=FF-100002');
		expect(notice(await a.next())).toEqual({ peer: 'joined' });
		expect(notice(await c.next())).toEqual({ peer: 'joined' });
	});

	it('has no room to join where nobody is, and no room to make where someone is', async () => {
		const lone = await join('EMPTY?as=join&id=FF-100011');
		expect(notice(await lone.next())).toEqual({ error: 'closed' });
		expect(await lone.next()).toEqual({ close: 4005 });
		const host = await join('TAKEN?as=make&id=FF-100012');
		const twin = await join('TAKEN?as=make&id=FF-100013');
		expect(notice(await twin.next())).toEqual({ error: 'taken' });
		expect(await twin.next()).toEqual({ close: 4004 });
		const guest = await join('TAKEN?as=join&id=FF-100014');
		expect(notice(await host.next())).toEqual({ peer: 'joined' });
		expect(notice(await guest.next())).toEqual({ peer: 'joined' });
	});

	it('closes the room behind its last player: a code whose host left is gone', async () => {
		const host = await join('GQNEH?as=make&id=FF-100021');
		host.ws.close(1000, 'bye');
		await host.next();
		const late = await join('GQNEH?as=join&id=FF-100022');
		expect(notice(await late.next())).toEqual({ error: 'closed' });
	});

	it('tells the other player when one leaves', async () => {
		const a = await join('LEAVE');
		const b = await join('LEAVE');
		await a.next();
		await b.next();
		b.ws.close(1000, 'bye');
		expect(notice(await a.next())).toEqual({ peer: 'left' });
	});

	it('closes a socket that sends a message over the size limit', async () => {
		const a = await join('HUGEE');
		const b = await join('HUGEE');
		await a.next();
		await b.next();
		a.ws.send(new Uint8Array(MAX_BYTES + 1));
		expect(await a.next()).toEqual({ close: 4002 });
		expect(notice(await b.next())).toEqual({ peer: 'left' });
	});

	it('closes a socket that floods', async () => {
		const a = await join('SPAMM');
		const b = await join('SPAMM');
		await a.next();
		await b.next();
		// Its burst all but spent (the test shouldn't depend on how fast this machine sends 400): then far over the rate.
		await runInDurableObject(env.ROOMS.getByName('SPAMM'), (_room, state) => {
			for (const ws of state.getWebSockets()) ws.serializeAttachment({ ...ws.deserializeAttachment(), left: 3, at: Date.now() });
		});
		for (let i = 0; i < 250; i++) a.ws.send(new Uint8Array([i]));
		let got;
		do got = await a.next();
		while (!got.close);
		expect(got).toEqual({ close: 4003 });
	});

	// plans/18 B19: after a 3 s stall everything came at once, and the relay threw an honest player out.
	it('keeps a player whose network stalled and then delivered everything at once', async () => {
		const a = await join('STALL');
		const b = await join('STALL');
		await a.next();
		await b.next();
		const held = MAX_PER_SECOND * 10;
		for (let i = 0; i < held; i++) a.ws.send(new Uint8Array([i % 200]));
		for (let i = 0; i < held; i++) expect(bytes(await b.next())).toEqual([i % 200]);
		expect(allowance(MAX_BURST, 0, 0)).toBe(MAX_BURST - 1);
		expect(allowance(0.5, 0, 0)).toBeLessThan(0);
		expect(allowance(0, 0, 1000)).toBe(MAX_PER_SECOND - 1);
		expect(allowance(5, 0, 3_600_000)).toBe(MAX_BURST - 1); // a long quiet saves up no more than one burst
		expect(allowance(5, 1000, 0)).toBe(4); // a clock that went back gives nothing
	});

	it("keeps a player's log line to itself and never passes text on", async () => {
		const a = await join('LGTXT');
		const b = await join('LGTXT');
		await a.next();
		await b.next();
		a.ws.send(JSON.stringify({ log: { result: 'escaped', seconds: 140, mode: 'hard' } }));
		a.ws.send(JSON.stringify({ peer: 'left' })); // a player can't fake the room's own notices
		a.ws.send(new Uint8Array([5]));
		expect(bytes(await b.next())).toEqual([5]);
	});
});

describe('the door', () => {
	it('exports only the Worker, its room and the player directory: the runtime takes every export for an entrypoint', async () => {
		expect(Object.keys(await import('../src/index.js')).sort()).toEqual(['Directory', 'Room', 'default']);
	});

	it('opens only /room/<5 letters> as a websocket', async () => {
		expect((await join('abcde')).status).toBe(404);
		expect((await join('ABCD')).status).toBe(404);
		expect((await join('ABCD0')).status).toBe(404); // no 0/O or 1/I: they look alike
		const plain = await worker.fetch(new Request('http://relay/room/ABCDE'), env);
		expect(plain.status).toBe(426);
		expect((await worker.fetch(new Request('http://relay/'), env)).status).toBe(404);
	});

	it('lets in CrazyGames pages, localhost and sockets without a page; turns other sites away', async () => {
		expect((await join('PAGES', { Origin: 'https://evil.example' })).status).toBe(403);
		expect((await join('PAGES', { Origin: 'https://notcrazygames.com' })).status).toBe(403);
		expect((await join('PAGES', { Origin: 'https://games.crazygames.com' })).status).toBe(101);
		expect((await join('PAGES', { Origin: 'http://localhost:8060' })).status).toBe(101);
	});

	it('matches whole hostnames', () => {
		const list = 'crazygames.com,localhost';
		expect(originAllowed('https://crazygames.com', list)).toBe(true);
		expect(originAllowed('https://a.b.crazygames.com', list)).toBe(true);
		expect(originAllowed('https://crazygames.com.evil.example', list)).toBe(false);
		expect(originAllowed('not a url', list)).toBe(false);
		expect(originAllowed(null, list)).toBe(true);
		expect(originAllowed('https://localhost', '')).toBe(false);
	});
});
