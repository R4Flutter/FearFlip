// Which player names the directory refuses (audit H-05, 28 Nov 2026): slurs, sexual words and abuse in English,
// Hindi (romanised) and Spanish, plus names that pass for the game's own staff. A name is folded first (lower case,
// look-alike digits and symbols read as letters, repeated letters squeezed), so "N1GG4", "f.u.u.c.k" and "SH1T" are
// caught. A short or ambiguous word (WHOLE) only counts as a word on its own ("ASS" but not "BASS", "PUTA" but not
// "COMPUTADORA"); the rest (ANYWHERE) count inside a longer name too. A list catches the obvious; reports
// (POST /report) catch the rest. Kept out of index.js for the same reason as rules.js.

const LOOKALIKES = { 0: 'o', 1: 'i', 2: 'z', 3: 'e', 4: 'a', 5: 's', 6: 'g', 7: 't', 8: 'b', 9: 'g', '@': 'a', $: 's', '!': 'i', '|': 'i', '+': 't' };

// Found anywhere in the folded name, its separators dropped.
const ANYWHERE = [
	// English
	'fuck', 'fuk', 'fck', 'shit', 'bitch', 'cunt', 'nigger', 'nigga', 'faggot', 'fagot', 'retard', 'tranny', 'whore',
	'slut', 'pussy', 'penis', 'vagina', 'porn', 'dildo', 'blowjob', 'handjob', 'jizz', 'cocksuck', 'wank', 'bastard',
	'motherfuck', 'asshole', 'ashole', 'arsehole', 'molest', 'pedophil', 'paedo', 'incest', 'hitler',
	'killyourself', 'terrorist', 'chink', 'beaner', 'wetback', 'gook', 'dyke', 'twat',
	// Hindi, romanised
	'madarchod', 'maderchod', 'bhenchod', 'behenchod', 'benchod', 'bhosdi', 'bhosad', 'chutiya', 'chutiye', 'chutia',
	'gandu', 'gaandu', 'lavde', 'lawde', 'lodu', 'harami', 'haramkhor', 'chinal', 'bhadwa', 'bhadva', 'jhaat',
	'chod',
	// Spanish
	'pendejo', 'mierda', 'cabron', 'maricon', 'putamadre', 'chinga', 'culero',
	// The game's own staff
	'fearflipteam', 'fearflipstaff', 'fearflipofficial', 'fearflipadmin', 'fearflipdev', 'moderator',
];

// Only as a whole word of the name (split at spaces, - and _).
const WHOLE = ['ass', 'fag', 'dick', 'cock', 'cum', 'tit', 'tits', 'anal', 'rape', 'rapist', 'raping', 'sex', 'pedo', 'kys',
	'spic', 'kike', 'paki', 'coon', 'homo', 'puta', 'puto', 'joto', 'lund', 'randi', 'bsdk', 'kkk', 'nazi',
	'nazis', 'verga', 'lauda', 'admin'];

// The name as the lists read it: lower case, look-alikes swapped, anything else that isn't a letter a space.
function fold(name) {
	return [...String(name).toLowerCase()].map((c) => LOOKALIKES[c] ?? (/[a-z]/.test(c) ? c : ' ')).join('');
}

const squeeze = (text) => text.replace(/(.)\1+/g, '$1');

// True when `name` may stand in the directory.
export function nameAllowed(name) {
	const folded = fold(name);
	const joined = folded.replace(/ /g, '');
	const words = folded.split(/ +/).filter(Boolean);
	for (const text of [joined, squeeze(joined)]) {
		if (ANYWHERE.some((word) => text.includes(word))) return false;
	}
	return !words.some((word) => WHOLE.includes(word) || WHOLE.includes(squeeze(word)));
}
