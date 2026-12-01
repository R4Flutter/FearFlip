import { env } from 'cloudflare:workers';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import worker, { check, LIMITS } from '../src/index.js';

const INSTALL = 'a'.repeat(32);
const OTHER = 'b'.repeat(32);
const NOW = Date.parse('2027-01-11T12:00:00Z');
const T = (offsetDays) => Math.floor((NOW + offsetDays * 86400e3) / 1000);

const post = (body) =>
	worker.fetch(new Request('https://a.test/v1/events', { method: 'POST', body: JSON.stringify(body), headers: { 'Content-Type': 'application/json' } }), env);
const stats = (key = 'test-stats-key') =>
	worker.fetch(new Request('https://a.test/v1/stats', { headers: key ? { Authorization: `Bearer ${key}` } : {} }), env);
const send = (install, from, to, extra = {}, t = T(0)) => ({
	install,
	v: '1.0',
	os: 'Windows',
	events: Array.from({ length: to - from + 1 }, (_, i) => ({ e: 'floor', t, q: from + i, mode: 'campaign', floor: 1, ...extra })),
});

beforeEach(async () => {
	vi.useFakeTimers({ toFake: ['Date'] });
	vi.setSystemTime(NOW);
	await env.DB.batch(['batches', 'installs', 'active_days'].map((t) => env.DB.prepare(`DELETE FROM ${t}`)));
});

afterEach(() => vi.useRealTimers());

describe('POST /v1/events', () => {
	it('answers the last number it took and keeps the batch', async () => {
		const res = await post(send(INSTALL, 1, 5));
		expect(res.status).toBe(200);
		expect(await res.json()).toEqual({ took: 5 });
		const row = await env.DB.prepare('SELECT first_q, last_q FROM batches').first();
		expect(row).toEqual({ first_q: 1, last_q: 5 });
	});

	it('takes a resent head exactly once, and a grown resend replaces it', async () => {
		await post(send(INSTALL, 1, 5));
		await post(send(INSTALL, 1, 5)); // the answer was lost: the same head again
		await post(send(INSTALL, 1, 8)); // the head grew before the resend
		await post(send(INSTALL, 1, 3)); // an older, shorter copy changes nothing
		const rows = (await env.DB.prepare('SELECT first_q, last_q, body FROM batches').all()).results;
		expect(rows).toHaveLength(1);
		expect(rows[0].last_q).toBe(8);
		expect(JSON.parse(rows[0].body)).toHaveLength(8);
	});

	it('refuses what is not a send', async () => {
		expect((await post({ install: 'nope', events: [{ e: 'x', q: 1 }] })).status).toBe(400);
		expect((await post({ install: INSTALL, events: [] })).status).toBe(400);
		expect((await post({ install: INSTALL, events: [{ e: 'x', q: 0 }] })).status).toBe(400);
		expect((await post({ install: INSTALL, events: [{ e: 'x', q: 1, pad: 'x'.repeat(LIMITS.eventBytes) }] })).status).toBe(400);
		expect(check({ install: INSTALL, events: Array(LIMITS.events + 1).fill({ e: 'x', q: 1 }) })).toBe('bad_events');
		const raw = await worker.fetch(new Request('https://a.test/v1/events', { method: 'POST', body: '{nope' }), env);
		expect(raw.status).toBe(400);
	});

	it('counts each day an install played by the events own clocks', async () => {
		await post(send(INSTALL, 1, 2, {}, T(-1)));
		await post(send(INSTALL, 3, 3, {}, T(0)));
		await post(send(INSTALL, 4, 4, {}, T(400))); // a clock far ahead counts as today
		const days = (await env.DB.prepare('SELECT day FROM active_days ORDER BY day').all()).results.map((r) => r.day);
		expect(days).toEqual(['2027-01-10', '2027-01-11']);
		const first = await env.DB.prepare('SELECT first_day FROM installs').first();
		expect(first.first_day).toBe('2027-01-10');
	});

	it('answers a browser preflight', async () => {
		const res = await worker.fetch(new Request('https://a.test/v1/events', { method: 'OPTIONS' }), env);
		expect(res.status).toBe(204);
		expect(res.headers.get('Access-Control-Allow-Origin')).toBe('*');
	});
});

describe('GET /v1/stats', () => {
	it('needs the key', async () => {
		expect((await stats(null)).status).toBe(401);
		expect((await stats('wrong')).status).toBe(401);
	});

	it('gives D1 and D7 by cohort, the funnel and deaths by floor', async () => {
		// INSTALL: installed 7 days ago, back the next day and today (D1 + D7). OTHER: installed 7 days ago, never back.
		await post({ install: INSTALL, events: [{ e: 'install', t: T(-7), q: 1 }, { e: 'tutorial_done', t: T(-7), q: 2 }] });
		await post(send(INSTALL, 3, 3, {}, T(-6)));
		await post({ install: INSTALL, events: [{ e: 'death', t: T(0), q: 4, mode: 'campaign', floor: 2, progress: 0.9 }] });
		await post({ install: OTHER, events: [{ e: 'install', t: T(-7), q: 1 }] });
		const body = await (await stats()).json();
		expect(body.cohorts).toEqual([{ cohort: '2027-01-04', installs: 2, d1: 1, d7: 1, d30: 0 }]);
		const funnel = Object.fromEntries(body.funnel.map((f) => [f.step, f.installs]));
		expect(funnel['0 install']).toBe(2);
		expect(funnel['3 tutorial done']).toBe(1);
		expect(funnel['4 floor 1 cleared']).toBe(1);
		expect(body.deaths).toEqual([{ floor: 2, deaths: 1, progress: 0.9 }]);
		expect(body.dau.find((d) => d.day === '2027-01-11').players).toBe(1);
	});

	it('serves the dashboard page without the key in its address', async () => {
		const res = await worker.fetch(new Request('https://a.test/v1/dashboard'), env);
		expect(res.status).toBe(200);
		expect(await res.text()).toContain('Authorization');
	});
});
