// The stats page (GET /v1/dashboard): asks for the key, keeps it in this browser only, and draws /v1/stats.
export const DASHBOARD = `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex">
<title>FearFlip · play stats</title>
<style>
:root { color-scheme: dark; --ink: #0b070b; --bone: #ebe0d1; --dim: #a8a1a6; --gold: #ffc247; --line: #2a2229; }
* { box-sizing: border-box; }
body { margin: 0; background: var(--ink); color: var(--bone); font: 15px/1.45 system-ui, sans-serif; }
main { max-width: 960px; margin: 0 auto; padding: 32px 20px 64px; }
h1 { font-size: 22px; letter-spacing: .04em; margin: 0 0 4px; }
h2 { font-size: 13px; letter-spacing: .12em; text-transform: uppercase; color: var(--gold); margin: 32px 0 8px; }
p { color: var(--dim); margin: 0 0 16px; max-width: 62ch; }
form { display: flex; gap: 8px; margin: 16px 0; max-width: 480px; }
input { flex: 1; background: #151015; border: 1px solid var(--line); color: var(--bone); padding: 8px 10px; border-radius: 6px; }
button { background: var(--gold); color: #1a1205; border: 0; border-radius: 6px; padding: 8px 14px; font-weight: 600; cursor: pointer; }
table { width: 100%; border-collapse: collapse; font-variant-numeric: tabular-nums; }
th, td { text-align: right; padding: 6px 10px; border-bottom: 1px solid var(--line); }
th:first-child, td:first-child { text-align: left; }
th { color: var(--dim); font-weight: 500; font-size: 13px; }
.bar { display: inline-block; height: 8px; background: var(--gold); border-radius: 2px; vertical-align: middle; margin-right: 8px; }
.empty { color: var(--dim); padding: 6px 0; }
#error { color: #ff6b5b; }
</style></head><body><main>
<h1>FearFlip · play stats</h1>
<p>Opt-in and anonymous. An install counts as back on day N if it played on that exact UTC day after its first.</p>
<form id="form"><input id="key" type="password" placeholder="Stats key" autocomplete="current-password"><button>Show</button></form>
<div id="error"></div><div id="out"></div>
<script>
const $ = (id) => document.getElementById(id);
const pct = (n, d) => (d ? Math.round((100 * n) / d) + '%' : '–');
const esc = (s) => String(s ?? '').replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);
function table(head, rows) {
  if (!rows.length) return '<div class="empty">Nothing yet.</div>';
  return '<table><tr>' + head.map((h) => '<th>' + esc(h) + '</th>').join('') + '</tr>' +
    rows.map((r) => '<tr>' + r.map((c) => '<td>' + c + '</td>').join('') + '</tr>').join('') + '</table>';
}
async function load(key) {
  const res = await fetch('/v1/stats', { headers: { Authorization: 'Bearer ' + key } });
  if (!res.ok) { $('error').textContent = res.status === 401 ? 'Wrong key.' : 'Could not load (' + res.status + ').'; return; }
  $('error').textContent = '';
  localStorage.setItem('ffStatsKey', key);
  const s = await res.json();
  const top = Math.max(1, ...s.funnel.map((f) => f.installs));
  $('out').innerHTML =
    '<h2>Retention by install day</h2>' + table(['Cohort', 'Installs', 'D1', 'D7', 'D30'],
      s.cohorts.map((c) => [esc(c.cohort), c.installs, pct(c.d1, c.installs), pct(c.d7, c.installs), pct(c.d30, c.installs)])) +
    '<h2>Daily players</h2>' + table(['Day', 'Players'], s.dau.map((d) => [esc(d.day), d.players])) +
    '<h2>First session funnel (60 days)</h2>' + table(['Step', 'Installs'],
      s.funnel.map((f) => [esc(f.step.slice(2)), '<span class="bar" style="width:' + Math.round(160 * f.installs / top) + 'px"></span>' + f.installs])) +
    '<h2>Campaign deaths by floor (30 days)</h2>' + table(['Floor', 'Deaths', 'Avg route progress'],
      s.deaths.map((d) => [esc(d.floor), d.deaths, d.progress == null ? '–' : Math.round(100 * d.progress) + '%'])) +
    '<h2>Events (7 days)</h2>' + table(['Event', 'Count', 'Installs'], s.events.map((e) => [esc(e.event), e.count, e.installs]));
}
$('form').addEventListener('submit', (e) => { e.preventDefault(); load($('key').value); });
const saved = localStorage.getItem('ffStatsKey');
if (saved) { $('key').value = saved; load(saved); }
</script></main></body></html>`;
