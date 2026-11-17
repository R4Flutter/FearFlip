import { env } from 'cloudflare:workers';
import { describe, expect, it } from 'vitest';
import worker from '../src/index.js';

// The player directory (Profile.publish, Profile.search): a game puts its player's card up, anyone finds it by the
// start of the name or by FearFlip ID.

const KEY = 'ab'.repeat(16); // a game's own secret, 32 hex digits (Profile.secret)
const STATS = { level: 3, title: 'survivor', frame: 'ash', avatar: 'runner', vs_matches: 2, vs_wins: 1, floors: 30, deaths: 12 };

const ask = (path, init = {}) => worker.fetch(new Request(`http://relay${path}`, init), env);
const publish = (body, headers = {}) =>
	ask('/player', { method: 'POST', body: JSON.stringify(body), headers: { 'Content-Type': 'application/json', ...headers } });
const card = (id, name, more = {}) => ({ id, secret: KEY, name, card: { ...STATS }, ...more });
const find = async (q) => {
	const response = await ask(`/players?q=${encodeURIComponent(q)}`);
	expect(response.status).toBe(200);
	return (await response.json()).players;
};

describe('the player directory', () => {
	it('finds a card by the start of its name, in any case, and by its FearFlip ID', async () => {
		expect((await publish(card('FF-100001', 'Rusty'))).status).toBe(200);
		expect(await find('ru')).toEqual([{ ...STATS, id: 'FF-100001', name: 'RUSTY' }]);
		expect(await find('rusty')).toHaveLength(1);
		expect(await find('rustyx')).toEqual([]);
		expect(await find('usty')).toEqual([]); // the start of a name, not any part of it
		expect((await find('ff-100001')).map((p) => p.name)).toEqual(['RUSTY']);
		expect(await find('')).toEqual([]);
	});

	it('keeps a card up to date for the game that put it up, and its ID from anyone else', async () => {
		await publish(card('FF-100002', 'Ivy'));
		expect((await publish(card('FF-100002', 'Ivy', { card: { ...STATS, floors: 31 } }))).status).toBe(200);
		expect((await find('IVY'))[0].floors).toBe(31);
		const thief = await publish(card('FF-100002', 'Thief', { secret: 'cd'.repeat(16) }));
		expect(thief.status).toBe(409);
		expect(await thief.json()).toEqual({ error: 'taken' });
		expect(await find('THIEF')).toEqual([]);
		expect((await find('IVY'))[0].floors).toBe(31);
	});

	it('turns away anything that is not a card', async () => {
		const bad = [
			card('FF-12345', 'Short'),
			card('FF-100003', 'Keyless', { secret: 'x' }),
			card('FF-100003', 'N'.repeat(25)), // past Versus.MAX_NAME
			card('FF-100003', 'Bell\u0007'),
			card('FF-100003', 'Deep', { card: { level: { nested: 1 } } }),
			card('FF-100003', 'Minus', { card: { floors: -1 } }),
			card('FF-100003', 'Half', { card: { floors: 1.5 } }),
			card('FF-100003', 'Shout', { card: { title: 'SURVIVOR' } }),
			card('FF-100003', 'Wide', { card: Object.fromEntries([...Array(25)].map((_, i) => [`k${i}`, i])) }),
		];
		for (const body of bad) expect((await publish(body)).status, JSON.stringify(body)).toBe(400);
		expect((await ask('/player', { method: 'POST', body: 'not json' })).status).toBe(400);
		expect((await ask('/player', { method: 'POST', body: 'x'.repeat(5000) })).status).toBe(413);
		expect(await find('FF-100003')).toEqual([]);
	});

	it('answers at most 20 names, A to Z', async () => {
		for (let i = 0; i < 23; i++) await publish(card(`FF-2000${String(i).padStart(2, '0')}`, `Moth ${String.fromCharCode(90 - i)}`));
		const names = (await find('moth')).map((p) => p.name);
		expect(names).toHaveLength(20);
		expect(names).toEqual([...names].sort());
	});

	it('serves only the pages a room lets in, and answers their preflight', async () => {
		const page = { Origin: 'https://games.crazygames.com' };
		const preflight = await ask('/player', { method: 'OPTIONS', headers: page });
		expect(preflight.status).toBe(204);
		expect(preflight.headers.get('Access-Control-Allow-Origin')).toBe(page.Origin);
		expect(preflight.headers.get('Access-Control-Allow-Headers')).toContain('Content-Type');
		expect((await ask('/players?q=a', { headers: page })).headers.get('Access-Control-Allow-Origin')).toBe(page.Origin);
		const elsewhere = { Origin: 'https://elsewhere.example' };
		expect((await ask('/players?q=a', { headers: elsewhere })).status).toBe(403);
		expect((await publish(card('FF-100004', 'Evil'), elsewhere)).status).toBe(403);
	});
});
