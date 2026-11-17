// What the player directory checks (Profile.publish, Profile.search). Kept out of index.js for the same reason as
// rules.js: every export of the main module is taken for an entrypoint.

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
