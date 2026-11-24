import { env } from 'cloudflare:workers';
import { describe, expect, it } from 'vitest';
import worker from '../src/index.js';

// The friends drawer (Profile.here, Profile.invite): a game on its dashboard says "here" every so often and hears back
// its friends' cards (online or how long ago) and the invites waiting for it; a friend is asked into a VERSUS room.

const KEY = 'ab'.repeat(16);
const OTHER_KEY = 'cd'.repeat(16);
const STATS = { level: 3, title: 'survivor', frame: 'ash', avatar: 'runner', floors: 30, deaths: 12 };

const ask = (path, init = {}) => worker.fetch(new Request(`http://relay${path}`, init), env);
const post = (path, body) => ask(path, { method: 'POST', body: JSON.stringify(body), headers: { 'Content-Type': 'application/json' } });
const publish = (id, name, secret = KEY) => post('/player', { id, secret, name, card: { ...STATS } });
const here = async (id, friends = [], secret = KEY) => {
	const response = await post('/here', { id, secret, friends });
	return { status: response.status, body: await response.json() };
};

describe('the friends drawer', () => {
	it('says who is online, who was here a while ago and who never was', async () => {
		await publish('FF-300001', 'Ash');
		await publish('FF-300002', 'Birch', OTHER_KEY);
		await publish('FF-300003', 'Cedar');
		await here('FF-300002', [], OTHER_KEY); // Birch is on the dashboard
		const { status, body } = await here('FF-300001', ['FF-300002', 'FF-300003', 'FF-399999', 'FF-300001', 'FF-300002']);
		expect(status).toBe(200);
		expect(body.invites).toEqual([]);
		expect(body.friends).toEqual([
			{ ...STATS, id: 'FF-300002', name: 'BIRCH', online: true, ago: 0 },
			{ ...STATS, id: 'FF-300003', name: 'CEDAR', online: false, ago: -1 }, // never said "here"
		]); // no card under FF-399999, and you aren't your own friend
	});

	it('delivers an invite to the friend it names, once they say "here"', async () => {
		await publish('FF-300011', 'Dusk');
		await publish('FF-300012', 'Elm', OTHER_KEY);
		expect((await post('/invite', { id: 'FF-300011', secret: KEY, to: 'FF-300012', room: 'ABCDE' })).status).toBe(200);
		expect((await post('/invite', { id: 'FF-300011', secret: KEY, to: 'FF-300012', room: 'FGHJK' })).status).toBe(200);
		const { body } = await here('FF-300012', [], OTHER_KEY);
		expect(body.invites).toEqual([{ ...STATS, id: 'FF-300011', name: 'DUSK', room: 'FGHJK', ago: 0 }]); // the newer room
		expect((await here('FF-300011')).body.invites).toEqual([]); // not the sender's
	});

	it("keeps a player's invites and presence theirs", async () => {
		await publish('FF-300021', 'Fern');
		await publish('FF-300022', 'Gale', OTHER_KEY);
		await post('/invite', { id: 'FF-300021', secret: KEY, to: 'FF-300022', room: 'ABCDE' });
		expect((await here('FF-300022', [], KEY)).status).toBe(409); // Fern's key can't read Gale's invites
		const forged = await post('/invite', { id: 'FF-300022', secret: KEY, to: 'FF-300021', room: 'ABCDE' });
		expect(forged.status).toBe(403);
		expect(await forged.json()).toEqual({ error: 'not yours' });
		const nobody = await post('/invite', { id: 'FF-300021', secret: KEY, to: 'FF-388888', room: 'ABCDE' });
		expect(nobody.status).toBe(404);
	});

	it('turns away anything that is not a "here" or an invite', async () => {
		const bad = [
			['/here', { id: 'FF-300031', secret: 'x', friends: [] }],
			['/here', { id: 'FF-300031', secret: KEY, friends: 'FF-300032' }],
			['/here', { id: 'FF-300031', secret: KEY, friends: ['nobody'] }],
			['/here', { id: 'FF-300031', secret: KEY, friends: [...Array(51)].map((_, i) => `FF-4000${String(i).padStart(2, '0')}`) }],
			['/invite', { id: 'FF-300031', secret: KEY, to: 'FF-300032', room: 'ABCD0' }], // no 0 in a code
			['/invite', { id: 'FF-300031', secret: KEY, to: 'FF-300031', room: 'ABCDE' }], // not yourself
			['/invite', { id: 'FF-300031', secret: KEY, room: 'ABCDE' }],
		];
		for (const [path, body] of bad) expect((await post(path, body)).status, JSON.stringify(body)).toBe(400);
		expect((await ask('/here')).status).toBe(404); // a GET
	});
});
