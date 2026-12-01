// What the player directory checks (Profile.publish, Profile.search, and the friends drawer's Profile.here and
// Profile.invite). Kept out of index.js for the same reason as rules.js: every export of the main module is taken for
// an entrypoint.
import { CODE } from './rules.js';

// Profile.new_id: "FF-" and six digits.
export const ID = /^FF-\d{6}$/;
// Profile.secret: 16 random bytes in hex, which only the game that minted them knows.
const SECRET = /^[0-9a-f]{32}$/;
// Versus.MAX_NAME.
const MAX_NAME = 24;
// A card is flat: counts, and style ids (Profile.STYLE) under short lower-case keys.
const MAX_KEYS = 24;
const WORD = /^[a-z0-9_]{1,24}$/;
const CONTROL = /[\u0000-\u001f\u007f]/;
export const MAX_BODY = 2048;
export const MAX_FOUND = 20;

// A card the game put up ({id, secret, name, card}), or null when it isn't one. The name is kept in upper case, as
// the game shows names.
export function cleanCard(body) {
	if (!body || typeof body !== 'object') return null;
	const { id, secret, name, card } = body;
	if (typeof id !== 'string' || !ID.test(id) || typeof secret !== 'string' || !SECRET.test(secret)) return null;
	if (typeof name !== 'string' || name.length > MAX_NAME || CONTROL.test(name)) return null;
	if (!card || typeof card !== 'object' || Array.isArray(card)) return null;
	const fields = Object.entries(card);
	if (fields.length > MAX_KEYS) return null;
	for (const [key, value] of fields) {
		const ok = typeof value === 'string' ? WORD.test(value) : Number.isSafeInteger(value) && value >= 0;
		if (!WORD.test(key) || !ok) return null;
	}
	return { id, secret, name: name.trim().toUpperCase(), card };
}

// Profile.MAX_FRIENDS: the most friends one "here" asks about.
export const MAX_FRIENDS = 50;
// A player counts as online this long after their game's last "here" (Profile.HERE_IDLE is 60 s on an idle dashboard,
// HERE_EVERY 20 s with the drawer open or in a room; audit MP-05): two idle ones can go missing.
export const ONLINE_MS = 150_000;
// An invite waits this long for the friend's next "here", then it's gone (a room outlives no one anyway).
export const INVITE_MS = 180_000;

// Who is asking ({id, secret}, the same pair a card goes up with), or null.
function who(body) {
	if (!body || typeof body !== 'object') return null;
	const { id, secret } = body;
	return typeof id === 'string' && ID.test(id) && typeof secret === 'string' && SECRET.test(secret) ? { id, secret } : null;
}

// A "here" ({id, secret, friends}): you're on the dashboard now, and which friends' cards you want back. Unknown,
// repeated and your own IDs in the list are dropped; past MAX_FRIENDS it isn't one. null when it isn't one.
export function cleanHere(body) {
	const me = who(body);
	const friends = body?.friends ?? [];
	if (!me || !Array.isArray(friends) || friends.length > MAX_FRIENDS) return null;
	if (!friends.every((friend) => typeof friend === 'string' && ID.test(friend))) return null;
	return { ...me, friends: [...new Set(friends)].filter((friend) => friend !== me.id) };
}

// A block or a report ({id, secret, player}, a block may carry `on: false` to lift it): about another player. null
// when it isn't one (yourself included).
export function cleanAbout(body) {
	const me = who(body);
	if (!me || typeof body.player !== 'string' || !ID.test(body.player) || body.player === me.id) return null;
	return { ...me, player: body.player, on: body.on !== false };
}

// Distinct players' reports that hide a card from search, ADDED YOU and invites until someone reviews it (audit H-05).
export const REPORTS_TO_HIDE = 3;

// An invite ({id, secret, to, room}): come to my VERSUS room. null when it isn't one.
export function cleanInvite(body) {
	const me = who(body);
	if (!me || typeof body.to !== 'string' || !ID.test(body.to) || body.to === me.id) return null;
	return typeof body.room === 'string' && CODE.test(body.room) ? { ...me, to: body.to, room: body.room } : null;
}

// Taking your invites to a room back ({id, secret, room}): it closed, or its match began. null when it isn't one.
export function cleanUninvite(body) {
	const me = who(body);
	return me && typeof body.room === 'string' && CODE.test(body.room) ? { ...me, room: body.room } : null;
}

// What a search asks: {id} for a FearFlip ID, else the names from `from` (inclusive) to `to` (exclusive), which is
// every name starting with it. null asks nothing.
export function query(text) {
	const q = String(text ?? '').trim().toUpperCase().slice(0, MAX_NAME);
	if (!q) return null;
	if (ID.test(q)) return { id: q };
	return { from: q, to: q.slice(0, -1) + String.fromCharCode(q.charCodeAt(q.length - 1) + 1) };
}

// The secret as the directory keeps it: only its SHA-256, so a leaked table can't put anyone's card up.
export async function hash(secret) {
	const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(secret));
	return [...new Uint8Array(digest)].map((byte) => byte.toString(16).padStart(2, '0')).join('');
}
