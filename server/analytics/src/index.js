// FearFlip's opt-in play stats (audit 27 Nov 2026, H-01). The game (godot/scripts/telemetry.gd) posts batches of
// numbered events; this keeps them in D1 and answers the last number it took, so the game drops exactly those.
// Routes:
//   POST /v1/events     {install, v, os, events: [{e, t, q, ...}]}  ->  {took: last q}
//   GET  /v1/stats      Authorization: Bearer <STATS_KEY>  ->  cohorts with D1/D7/D30, DAU, the first-session funnel,
//                       campaign deaths by floor, event counts
//   GET  /v1/dashboard  a page that asks for the key and draws /v1/stats (the key never goes in a URL)
// Free tier only: no paid binding, no cron. Each send writes ~3 rows (the batch, the install once, the day once).
import { DASHBOARD } from './dashboard.js';

export const LIMITS = { events: 200, bytes: 256 * 1024, eventBytes: 4096 };
const INSTALL = /^[0-9a-f]{32}$/;
const DAY_MS = 86400e3;
// Client clocks are trusted only inside this window: from 2026 to a day past now.
const EARLIEST = Date.parse('2026-01-01T00:00:00Z');

const CORS = {
	'Access-Control-Allow-Origin': '*',
	'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
	'Access-Control-Allow-Headers': 'Content-Type, Authorization',
	'Access-Control-Max-Age': '86400',
};

const json = (body, status = 200) => Response.json(body, { status, headers: CORS });
export const day = (ms) => new Date(ms).toISOString().slice(0, 10);

export default {
	async fetch(request, env) {
		const url = new URL(request.url);
		if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers: CORS });
		if (url.pathname === '/v1/events' && request.method === 'POST') return events(request, env);
		if (url.pathname === '/v1/stats' && request.method === 'GET') return stats(request, env);
		if (url.pathname === '/v1/dashboard' && request.method === 'GET') {
			if (!env.STATS_KEY) return json({ error: 'not_found' }, 404);
			return new Response(DASHBOARD, { headers: { 'Content-Type': 'text/html; charset=utf-8' } });
		}
		return json({ error: 'not_found' }, 404);
	},
};

// Checks one send: {install, v, os, events, first, last}, or the refusal's name.
export function check(body) {
	if (!body || typeof body !== 'object') return 'bad_body';
	if (typeof body.install !== 'string' || !INSTALL.test(body.install)) return 'bad_install';
	const list = body.events;
	if (!Array.isArray(list) || list.length === 0 || list.length > LIMITS.events) return 'bad_events';
	let first = Infinity;
	let last = -Infinity;
	for (const event of list) {
		if (!event || typeof event !== 'object' || typeof event.e !== 'string' || event.e.length > 40) return 'bad_event';
		if (!Number.isSafeInteger(event.q) || event.q < 1) return 'bad_number';
		if (JSON.stringify(event).length > LIMITS.eventBytes) return 'event_too_big';
		first = Math.min(first, event.q);
		last = Math.max(last, event.q);
	}
	const text = (value) => (typeof value === 'string' ? value.slice(0, 40) : '');
	return { install: body.install, v: text(body.v), os: text(body.os), events: list, first, last };
}

async function events(request, env) {
	const raw = await request.text();
	if (raw.length > LIMITS.bytes) return json({ error: 'too_big' }, 413);
	let parsed;
	try {
		parsed = JSON.parse(raw);
	} catch {
		return json({ error: 'bad_json' }, 400);
	}
	const send = check(parsed);
	if (typeof send === 'string') return json({ error: send }, 400);
	const now = Date.now();
	// The days this batch was played on, by the events' own clocks (offline play arrives later but counts on its day).
	const days = new Set();
	for (const event of send.events) {
		const t = Number(event.t) * 1000;
		days.add(day(Number.isFinite(t) && t >= EARLIEST && t <= now + DAY_MS ? t : now));
	}
	const sorted = [...days].sort();
	await env.DB.batch([
		// A resend of the same head (the answer was lost) lands on the same key: kept only if it grew.
		env.DB.prepare(
			`INSERT INTO batches (install, first_q, last_q, received, v, os, body) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7)
			 ON CONFLICT (install, first_q) DO UPDATE SET last_q = excluded.last_q, body = excluded.body, received = excluded.received
			 WHERE excluded.last_q > batches.last_q`,
		).bind(send.install, send.first, send.last, now, send.v, send.os, JSON.stringify(send.events)),
		env.DB.prepare('INSERT OR IGNORE INTO installs (install, first_day, os, v) VALUES (?1, ?2, ?3, ?4)').bind(
			send.install, sorted[0], send.os, send.v),
		...sorted.map((d) => env.DB.prepare('INSERT OR IGNORE INTO active_days (install, day) VALUES (?1, ?2)').bind(send.install, d)),
	]);
	return json({ took: send.last });
}

function authorized(request, env) {
	const header = request.headers.get('Authorization') || '';
	return Boolean(env.STATS_KEY) && header === `Bearer ${env.STATS_KEY}`;
}

const FUNNEL = `
	CASE
		WHEN json_extract(j.value, '$.e') = 'install' THEN '0 install'
		WHEN json_extract(j.value, '$.e') = 'tutorial_step' AND json_extract(j.value, '$.step') = 'KEY' THEN '1 tutorial: first key'
		WHEN json_extract(j.value, '$.e') = 'tutorial_step' AND json_extract(j.value, '$.step') = 'FLIPPED' THEN '2 tutorial: first flip'
		WHEN json_extract(j.value, '$.e') = 'tutorial_done' THEN '3 tutorial done'
		WHEN json_extract(j.value, '$.e') = 'floor' AND json_extract(j.value, '$.mode') = 'campaign' AND json_extract(j.value, '$.floor') = 1 THEN '4 floor 1 cleared'
		WHEN json_extract(j.value, '$.e') = 'floor' AND json_extract(j.value, '$.mode') = 'campaign' AND json_extract(j.value, '$.floor') = 3 THEN '5 floor 3 cleared'
		WHEN json_extract(j.value, '$.e') = 'floor' AND json_extract(j.value, '$.mode') = 'campaign' AND json_extract(j.value, '$.floor') = 10 THEN '6 Act I Gate'
	END`;

async function stats(request, env) {
	if (!env.STATS_KEY) return json({ error: 'not_found' }, 404);
	if (!authorized(request, env)) return json({ error: 'unauthorized' }, 401);
	const all = (sql, ...args) => env.DB.prepare(sql).bind(...args).all().then((r) => r.results);
	const now = Date.now();
	const back = (days) => now - days * DAY_MS;
	const [cohorts, dau, funnel, deaths, kinds] = await Promise.all([
		all(
			`SELECT i.first_day AS cohort, COUNT(*) AS installs,
			   SUM(EXISTS (SELECT 1 FROM active_days a WHERE a.install = i.install AND a.day = date(i.first_day, '+1 day'))) AS d1,
			   SUM(EXISTS (SELECT 1 FROM active_days a WHERE a.install = i.install AND a.day = date(i.first_day, '+7 day'))) AS d7,
			   SUM(EXISTS (SELECT 1 FROM active_days a WHERE a.install = i.install AND a.day = date(i.first_day, '+30 day'))) AS d30
			 FROM installs i WHERE i.first_day >= ?1 GROUP BY i.first_day ORDER BY i.first_day DESC`,
			day(back(60)),
		),
		all('SELECT day, COUNT(*) AS players FROM active_days WHERE day >= ?1 GROUP BY day ORDER BY day DESC', day(back(14))),
		all(
			`SELECT step, COUNT(DISTINCT install) AS installs FROM (
			   SELECT b.install AS install, ${FUNNEL} AS step FROM batches b, json_each(b.body) j WHERE b.received >= ?1
			 ) WHERE step IS NOT NULL GROUP BY step ORDER BY step`,
			back(60),
		),
		all(
			`SELECT json_extract(j.value, '$.floor') AS floor, COUNT(*) AS deaths,
			   ROUND(AVG(json_extract(j.value, '$.progress')), 2) AS progress
			 FROM batches b, json_each(b.body) j
			 WHERE b.received >= ?1 AND json_extract(j.value, '$.e') = 'death' AND json_extract(j.value, '$.mode') = 'campaign'
			 GROUP BY floor ORDER BY floor LIMIT 60`,
			back(30),
		),
		all(
			`SELECT json_extract(j.value, '$.e') AS event, COUNT(*) AS count, COUNT(DISTINCT b.install) AS installs
			 FROM batches b, json_each(b.body) j WHERE b.received >= ?1 GROUP BY event ORDER BY count DESC LIMIT 40`,
			back(7),
		),
	]);
	return json({ cohorts, dau, funnel, deaths, events: kinds });
}
