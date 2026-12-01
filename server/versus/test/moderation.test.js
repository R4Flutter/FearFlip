import { env } from 'cloudflare:workers';
import { describe, expect, it } from 'vitest';
import worker from '../src/index.js';
import { nameAllowed } from '../src/names.js';

// Moderation (audit H-05): names on the lists are refused, a block stops a player's invites and adds reaching you,
// reports hide a card at REPORTS_TO_HIDE, and a reviewer (env.REVIEW_KEY) clears or bans.

const KEY = 'ab'.repeat(16);
const OTHER = 'cd'.repeat(16);
const THIRD = 'ef'.repeat(16);
const STATS = { level: 3, title: 'survivor', frame: 'ash', avatar: 'runner', floors: 30, deaths: 12 };
const REVIEW = 'review-key-for-tests-0123456789';

const ask = (path, init = {}, bindings = env) => worker.fetch(new Request(`http://relay${path}`, init), bindings);
const post = (path, body, bindings = env) =>
	ask(path, { method: 'POST', body: JSON.stringify(body), headers: { 'Content-Type': 'application/json' } }, bindings);
const publish = (id, name, secret = KEY) => post('/player', { id, secret, name, card: { ...STATS } });
const here = async (id, friends = [], secret = KEY) => (await post('/here', { id, secret, friends })).json();
const find = async (q) => (await (await ask(`/players?q=${encodeURIComponent(q)}`)).json()).players.map((p) => p.id);
const reviewer = { ...env, REVIEW_KEY: REVIEW };

describe('names', () => {
	it('refuses slurs and abuse, look-alike spellings too, and lets ordinary names through', () => {
		for (const name of ['N1GG4', 'F.U.U.C.K', 'SH1T HEAD', 'ASS HAT', 'BEHENCHOD', 'PUTA', 'FEARFLIP TEAM', 'ADMIN', 'KYS'])
			expect(nameAllowed(name), name).toBe(false);
		for (const name of ['RUSTY', 'THERAPIST', 'TORPEDO', 'SKYSCRAPER', 'NIGAM', 'PEACOCK', 'NAZIR', 'BASS', 'GRAPE', 'MC STAN', 'NIGER', 'FEARFLIP FAN'])
			expect(nameAllowed(name), name).toBe(true);
	});

	it('keeps a refused name out of the directory and says why', async () => {
		const refused = await publish('FF-500001', 'Sh1t');
		expect(refused.status).toBe(422);
		expect(await refused.json()).toEqual({ error: 'name' });
		expect(await find('FF-500001')).toEqual([]);
		expect((await publish('FF-500001', 'Rowan')).status).toBe(200);
	});
});

describe('blocks', () => {
	it("stops a blocked player's invites and adds, without telling them", async () => {
		await publish('FF-500011', 'Ada');
		await publish('FF-500012', 'Troll', OTHER);
		await here('FF-500012', ['FF-500011'], OTHER); // Troll adds Ada
		expect((await post('/invite', { id: 'FF-500012', secret: OTHER, to: 'FF-500011', room: 'ABCDE' })).status).toBe(200);
		expect((await here('FF-500011')).invites).toHaveLength(1);
		expect((await post('/block', { id: 'FF-500011', secret: KEY, player: 'FF-500012' })).status).toBe(200);
		const after = await here('FF-500011');
		expect(after.invites).toEqual([]); // the waiting one went too
		expect(after.added).toEqual([]);
		const again = await post('/invite', { id: 'FF-500012', secret: OTHER, to: 'FF-500011', room: 'FGHJK' });
		expect(again.status).toBe(200); // it looks sent
		expect((await here('FF-500011')).invites).toEqual([]);
		expect((await post('/block', { id: 'FF-500011', secret: KEY, player: 'FF-500012', on: false })).status).toBe(200);
		expect((await here('FF-500011')).added.map((p) => p.id)).toEqual(['FF-500012']);
	});

	it('only blocks for the game that holds the ID, and never yourself', async () => {
		await publish('FF-500021', 'Bea');
		expect((await post('/block', { id: 'FF-500021', secret: OTHER, player: 'FF-500022' })).status).toBe(403);
		expect((await post('/block', { id: 'FF-500021', secret: KEY, player: 'FF-500021' })).status).toBe(400);
	});
});

describe('reports', () => {
	it('hides a card once enough players reported it, until a reviewer clears it', async () => {
		await publish('FF-500031', 'Rude Name');
		const reporters = [['FF-500032', KEY], ['FF-500033', OTHER], ['FF-500034', THIRD]];
		for (const [id, secret] of reporters) await publish(id, 'Reporter', secret);
		await here('FF-500031', ['FF-500032']); // Rude Name adds the first reporter
		for (const [id, secret] of reporters.slice(0, 2)) expect((await post('/report', { id, secret, player: 'FF-500031' })).status).toBe(200);
		expect((await post('/report', { id: 'FF-500032', secret: KEY, player: 'FF-500031' })).status).toBe(200); // counted once
		expect(await find('RUDE')).toEqual(['FF-500031']);
		await post('/report', { id: 'FF-500034', secret: THIRD, player: 'FF-500031' });
		expect(await find('RUDE')).toEqual([]);
		expect(await find('FF-500031')).toEqual([]);
		expect((await here('FF-500032', [], KEY)).added).toEqual([]);

		expect((await ask('/reports?key=wrong', {}, reviewer)).status).toBe(404);
		const list = await (await ask(`/reports?key=${REVIEW}`, {}, reviewer)).json();
		expect(list.reports).toContainEqual({ id: 'FF-500031', name: 'RUDE NAME', reports: 3, hidden: 'reports' });
		expect((await post('/review', { key: REVIEW, player: 'FF-500031', verdict: 'clear' }, reviewer)).status).toBe(200);
		expect(await find('RUDE')).toEqual(['FF-500031']);
		expect((await post('/review', { key: REVIEW, player: 'FF-500031', verdict: 'ban' }, reviewer)).status).toBe(200);
		expect(await find('RUDE')).toEqual([]);
	});

	it('takes reports only from a card holder about a card that exists, and has no review without a key', async () => {
		await publish('FF-500041', 'Cal');
		expect((await post('/report', { id: 'FF-500041', secret: OTHER, player: 'FF-500031' })).status).toBe(403);
		expect((await post('/report', { id: 'FF-500041', secret: KEY, player: 'FF-599999' })).status).toBe(404);
		expect((await post('/review', { key: REVIEW, player: 'FF-500041', verdict: 'ban' })).status).toBe(404); // env has no REVIEW_KEY
	});
});
