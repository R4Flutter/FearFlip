// What the relay checks (plans/12). Kept out of index.js: the Workers runtime takes every export of the main module
// for an entrypoint, so only the Worker and its Durable Object live there.

// Five letters with no 0/O or 1/I: they look alike when a friend reads a code out.
export const CODE = /^[A-HJ-NP-Z2-9]{5}$/;
export const PLAYERS = 2;
export const MAX_BYTES = 256;
// A player may send this much a second for as long as they like, and this much at once: a network that stalls delivers
// all it held together, and that's no flood (plans/18 B19: a 3 s stall got an honest player kicked). It covers a stall
// as long as a seat is ever held in a match, at the busiest a game gets.
export const MAX_PER_SECOND = 30;
export const MAX_BURST = 400;

// Why a game may not come into a room, as {error, code} (the notice it gets, then the close), or null to let it in.
// `ids` = the FearFlip IDs of the players in the room ('' for a game that sent none), `as` = what the game came to do
// ('make': CREATE, a fresh room; 'join': a friend's code or invite; anything else: an older game, let in as before),
// `id` = its own FearFlip ID (user, 24 Nov 2026: people could create a room and join it themselves). A room that's
// full is full; nobody plays their own profile; a code someone is already in can't be made again (both games would
// think they host); a code nobody is in has no room to join (the guest would wait alone, with no host to start).
export const REFUSALS = {
	full: { error: 'full', code: 4001 },
	taken: { error: 'taken', code: 4004 },
	closed: { error: 'closed', code: 4005 },
	self: { error: 'self', code: 4006 },
	seat: { error: 'seat', code: 4010 },
};

// Why the room closed a connection that was in it: the host closed the room, the host's connection was lost, nothing
// happened for too long, or the same player's new connection (or the next player) took its seat.
export const CLOSED = {
	host: { code: 4007, reason: 'host closed' },
	lost: { code: 4008, reason: 'host lost' },
	idle: { code: 4009, reason: 'idle' },
	replaced: { code: 4011, reason: 'replaced' },
};

// plans/18's deadlines. A dropped player's seat waits for them: longer for a host who is alone (on a phone, sending the
// code from another app can drop the game's connection, and nobody is kept waiting), shorter in a match.
export const HOLD_MS = 20_000;
export const HOLD_ALONE_MS = 120_000;
export const HOLD_MATCH_MS = 10_000;
// A room ends when nothing happens: one player waiting, two who never press PLAY, or a match that never ends.
export const ALONE_MS = 15 * 60_000;
export const TOGETHER_MS = 10 * 60_000;
export const MATCH_MS = 60 * 60_000;
// A connection that came to take a seat back must show its token this soon, and only so many may wait at once.
export const PENDING_MS = 5_000;
export const MAX_PENDING = 4;
// A game in a room sends the text "ping" every 10 s (Net.PING_TEXT); one that has and then goes quiet this long is gone.
const STALE_MS = 30_000;

// A player's allowance after a message at `now`, from what `left` at `at`: it refills at MAX_PER_SECOND up to MAX_BURST.
// Below 0 they've sent too much.
export function allowance(left, at, now) {
	return Math.min(MAX_BURST, left + (Math.max(0, now - at) / 1000) * MAX_PER_SECOND) - 1;
}

// Whether a connection's last ping (`at`, null for a game that never sent one) was too long ago.
export function staleSince(at, now) {
	return at != null && now - at.getTime() > STALE_MS;
}

export function refusal(ids, as, id, playing = false) {
	if (ids.length >= PLAYERS || (playing && ids.length > 0)) return REFUSALS.full;
	if (id && ids.includes(id)) return REFUSALS.self;
	if (as === 'make' && ids.length > 0) return REFUSALS.taken;
	if (as === 'join' && ids.length === 0) return REFUSALS.closed;
	return null;
}

// A browser page's Origin must be a listed hostname or under one; no Origin (desktop builds, tests) is fine.
export function originAllowed(origin, list = '') {
	if (!origin) return true;
	let host;
	try {
		host = new URL(origin).hostname;
	} catch {
		return false;
	}
	return list.split(',').map((name) => name.trim()).filter(Boolean).some((name) => host === name || host.endsWith('.' + name));
}
