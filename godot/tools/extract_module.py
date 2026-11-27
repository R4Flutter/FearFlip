"""Move top-level GDScript functions from a host script into a RefCounted module.

usage (from godot/): python tools/extract_module.py HOST.gd MODULE.gd ModuleClass HostClass ctx_var host_field first_func last_func [--dry]

Moves every top-level function from first_func through last_func (file order, inclusive, with the
doc comments directly above each) into MODULE.gd as instance methods of `class_name ModuleClass`.
Inside the moved code:
  * host vars / funcs                -> ctx.name      (ctx = `m`, typed HostClass)
  * host consts                      -> HostClass.NAME
  * bare inherited Node calls        -> ctx.call(...)
  * self                             -> ctx
Functions in the same module stay bare. The host keeps a forwarder for every moved function that is
referenced from outside the module (the host itself, other scripts, tests), so callers don't change.
Writes a report of anything it could not decide.
"""
import re, sys, os, glob

GLOBAL_FUNCS = set("""
abs absf absi acos acosh angle_difference asin asinh atan atan2 atanh bezier_derivative bezier_interpolate bytes_to_var
ceil ceilf ceili clamp clampf clampi cos cosh cubic_interpolate db_to_linear deg_to_rad ease error_string exp floor
floorf floori fmod fposmod hash instance_from_id inverse_lerp is_equal_approx is_finite is_inf is_instance_id_valid
is_instance_valid is_nan is_same is_zero_approx lerp lerp_angle lerpf linear_to_db log max maxf maxi min minf mini
move_toward nearest_po2 pingpong posmod pow print print_rich print_verbose printerr printraw prints printt push_error
push_warning rad_to_deg rand_from_seed randf randf_range randfn randi randi_range randomize remap rotate_toward round
roundf roundi seed sign signf signi sin sinh smoothstep snapped snappedf snappedi sqrt step_decimals str str_to_var
tan tanh type_convert type_string typeof var_to_bytes var_to_str weakref wrap wrapf wrapi
assert char convert dict_to_inst get_stack inst_to_dict len load preload print_debug print_stack range type_exists
int float bool ord Color8
""".split())
KEYWORDS = set("""
if elif else for while match when break continue pass return class class_name extends is in as self signal func static
const enum var await yield breakpoint true false null and or not PI TAU INF NAN super void int float bool
""".split())

TOKEN = re.compile(r'''
  (?P<str>(?:&|\^)?(?:"""[\s\S]*?"""|\'\'\'[\s\S]*?\'\'\'|"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'))
 |(?P<com>\#[^\n]*)
 |(?P<id>[A-Za-z_][A-Za-z_0-9]*)
 |(?P<other>[\s\S])
''', re.X)


def top_level_blocks(lines):
    """[(kind, name, start, end)] for top-level func blocks; start includes the ## doc lines above."""
    blocks = []
    i = 0
    n = len(lines)
    while i < n:
        mm = re.match(r'^(static )?func ([A-Za-z_0-9]+)', lines[i])
        if mm:
            start = i
            while start > 0 and lines[start - 1].startswith('##'):
                start -= 1
            j = i + 1
            while j < n and (lines[j].strip() == '' or lines[j].startswith('\t') or lines[j].startswith(' ')):
                j += 1
            # trailing blank lines belong to the gap, not the function
            end = j
            while end > i + 1 and lines[end - 1].strip() == '':
                end -= 1
            blocks.append((bool(mm.group(1)), mm.group(2), start, i, end))
            i = j
        else:
            i += 1
    return blocks


def host_members(text):
    vars_, consts, funcs = set(), set(), set()
    for line in text.split('\n'):
        mm = re.match(r'^(?:@[a-z_]+(?:\([^)]*\))?\s+)*(static\s+)?var\s+([A-Za-z_0-9]+)', line)
        if mm:
            (consts if mm.group(1) else vars_).add(mm.group(2))
        mm = re.match(r'^const\s+([A-Za-z_0-9]+)', line)
        if mm:
            consts.add(mm.group(1))
        mm = re.match(r'^(?:static\s+)?func\s+([A-Za-z_0-9]+)', line)
        if mm:
            funcs.add(mm.group(1))
        mm = re.match(r'^enum\s+([A-Za-z_0-9]+)', line)
        if mm:
            consts.add(mm.group(1))
        mm = re.match(r'^enum\s*\{([^}]*)\}', line)
        if mm:
            consts.update(re.findall(r'([A-Za-z_][A-Za-z_0-9]*)', mm.group(1).split('=')[0] if False else re.sub(r'=\s*[^,]+', '', mm.group(1))))
        mm = re.match(r'^(?:signal)\s+([A-Za-z_0-9]+)', line)
        if mm:
            vars_.add(mm.group(1))
    return vars_, consts, funcs


def locals_of(body):
    names = set()
    sig = body.split('\n', 1)[0]
    mm = re.search(r'\((.*)\)', sig)
    params = mm.group(1) if mm else ''
    for p in params.split(','):  # only each parameter's own name, never its type (`icon: Icon`)
        mp = re.match(r'\s*([A-Za-z_][A-Za-z_0-9]*)', p)
        if mp:
            names.add(mp.group(1))
    for v in re.finditer(r'\bvar\s+([A-Za-z_][A-Za-z_0-9]*)', body):
        names.add(v.group(1))
    for v in re.finditer(r'\bconst\s+([A-Za-z_][A-Za-z_0-9]*)', body):
        names.add(v.group(1))
    for v in re.finditer(r'\bfor\s+([A-Za-z_][A-Za-z_0-9]*)\s*(?::\s*[A-Za-z_0-9.\[\]]+\s*)?\bin\b', body):
        names.add(v.group(1))
    for v in re.finditer(r'\bfunc\s*(?:[A-Za-z_0-9]+)?\s*\(([^)]*)\)', body[len(sig):]):
        for p in re.finditer(r'([A-Za-z_][A-Za-z_0-9]*)\s*(?::|=|,|$)', v.group(1)):
            names.add(p.group(1))
    names -= {'int', 'float', 'bool', 'void', 'String'}
    return names


def rewrite(body, ctx, host_cls, hvars, hconsts, hfuncs, own, report, fname):
    loc = locals_of(body)
    out = []
    toks = [(m.lastgroup, m.group()) for m in TOKEN.finditer(body)]
    sig_done = False
    for k, (kind, val) in enumerate(toks):
        if kind != 'id':
            out.append(val)
            if val == '\n':
                sig_done = True
            continue
        # previous non-space token
        p = k - 1
        while p >= 0 and toks[p][0] == 'other' and toks[p][1] in ' \t':
            p -= 1
        prev = toks[p][1] if p >= 0 else ''
        q = k + 1
        while q < len(toks) and toks[q][0] == 'other' and toks[q][1] in ' \t':
            q += 1
        nxt = toks[q][1] if q < len(toks) else ''
        # $Node / %Unique only when the sigil touches the name and doesn't follow an operand (`"%d" % rule` is modulo)
        sigil = False
        if k >= 1 and toks[k - 1][1] in ('$', '%'):
            b = k - 2
            while b >= 0 and toks[b][0] == 'other' and toks[b][1] in ' \t':
                b -= 1
            before = toks[b] if b >= 0 else ('other', '\n')
            sigil = not (before[0] in ('id', 'str') or before[1] in (')', ']', '}') or before[1].isdigit())
        if prev in ('.', '@') or sigil or (prev == 'func' and not sig_done) or prev in ('var', 'const'):
            out.append(val)
            continue
        if val == 'self':
            out.append(ctx)
            report.append(f'{fname}: self -> {ctx}')
            continue
        if val in loc or val in KEYWORDS:
            out.append(val)
            continue
        if val in own:
            out.append(val)
            continue
        if val in hconsts:
            out.append(f'{host_cls}.{val}')
            continue
        if val in hvars or val in hfuncs:
            if prev == '{' or (nxt == '=' and prev in (',', '{')):
                report.append(f'{fname}: {val} may be a dict key')
            out.append(f'{ctx}.{val}')
            continue
        if val[0].islower() and nxt == '(' and val not in GLOBAL_FUNCS:
            out.append(f'{ctx}.{val}')
            report.append(f'{fname}: inherited call {val}() -> {ctx}.{val}()')
            continue
        if val[0].islower() and val not in GLOBAL_FUNCS and nxt != ':':
            report.append(f'{fname}: unknown bare name {val!r}')
        out.append(val)
    return ''.join(out)


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    dry = '--dry' in sys.argv
    host_path, mod_path, mod_cls, host_cls, ctx, field, first, last = args
    text = open(host_path, encoding='utf-8', newline='').read()
    lines = text.split('\n')
    blocks = top_level_blocks(lines)
    names = [b[1] for b in blocks]
    a, b = names.index(first), names.index(last)
    sel = blocks[a:b + 1]
    own = {s[1] for s in sel}
    static_moved = [s[1] for s in sel if s[0]]
    if static_moved:
        sys.exit(f'static funcs in range, move them by hand: {static_moved}')
    hvars, hconsts, hfuncs = host_members(text)
    report = []
    # who references each moved function outside the module?
    span_start, span_end = sel[0][2], sel[-1][4]
    rest_host = '\n'.join(lines[:span_start] + lines[span_end:])
    root = os.path.dirname(os.path.dirname(os.path.abspath(host_path)))
    others = ''
    for f in glob.glob(os.path.join(root, '**', '*.gd'), recursive=True):
        if os.path.abspath(f) in (os.path.abspath(host_path), os.path.abspath(mod_path)) or os.sep + 'addons' + os.sep in f:
            continue
        others += open(f, encoding='utf-8', errors='replace').read() + '\n'
    def strip_code(s):
        return ''.join(v for k, v in ((m.lastgroup, m.group()) for m in TOKEN.finditer(s)) if k not in ('com',))
    rest_code = strip_code(rest_host)
    others_code = strip_code(others)
    external = []
    for s in sel:
        nm = s[1]
        in_host = re.search(r'(?<![.\w])' + nm + r'\b', rest_code)
        in_other = re.search(r'\.' + nm + r'\b', others_code)
        as_string = re.search(r'["\']' + nm + r'["\']', rest_host + others)
        if as_string:
            report.append(f'{nm}: named in a string somewhere (call/has_method?) - forwarder kept')
        if in_host or in_other or as_string:
            external.append(nm)
    # host vars that only the moved code uses move into the module (state goes with its behaviour)
    moved_code = strip_code('\n'.join(lines[span_start:span_end]))
    var_blocks = {}
    i = 0
    while i < span_start:
        mm = re.match(r'^var\s+([A-Za-z_0-9]+)', lines[i])
        if mm:
            st = i
            while st > 0 and lines[st - 1].startswith('##'):
                st -= 1
            depth = 0
            j = i
            while True:
                code = strip_code(lines[j])
                depth += sum(code.count(c) for c in '([{') - sum(code.count(c) for c in ')]}')
                j += 1
                if depth <= 0 or j >= span_start:
                    break
            var_blocks[mm.group(1)] = (st, i, j)
            i = j
        else:
            i += 1
    own_vars = set()
    for v, (st, di, en) in var_blocks.items():
        if not re.search(r'(?<![.\w])' + v + r'\b', moved_code):
            continue
        decl = strip_code('\n'.join(lines[di:en]))
        rest_wo = strip_code('\n'.join(lines[:st] + lines[en:span_start] + lines[span_end:]))
        if re.search(r'(?<![.\w])' + v + r'\b', rest_wo) or re.search(r'\.' + v + r'\b', others_code) \
                or re.search(r'["\']' + v + r'["\']', rest_host + others):
            continue
        init = decl.split('=', 1)[1] if '=' in decl else ''
        if any(re.search(r'(?<![.\w])' + h + r'\b', init) for h in (hvars | hfuncs) - {v}):
            report.append(f'var {v}: only module uses it, but its initializer reads host state - left in host')
            continue
        own_vars.add(v)
    moved_var_text = []
    drop = set()
    for v in sorted(own_vars, key=lambda x: var_blocks[x][0]):
        st, di, en = var_blocks[v]
        block = '\n'.join(lines[st:en])
        moved_var_text.append(rewrite(block, ctx, host_cls, set(), hconsts, set(), own | own_vars, [], 'var ' + v))
        drop.update(range(st, en))
    own_all = own | own_vars
    bodies = []
    forwarders = []
    for s in sel:
        _, nm, start, sig_i, end = s
        doc = '\n'.join(lines[start:sig_i])
        body = '\n'.join(lines[sig_i:end])
        new_body = rewrite(body, ctx, host_cls, hvars, hconsts, hfuncs, own_all, report, nm)
        bodies.append((doc + '\n' if doc else '') + new_body)
        if nm in external:
            sig = lines[sig_i]
            # gather multi-line signature
            k = sig_i
            while not lines[k].rstrip().endswith(':'):
                k += 1
                sig += '\n' + lines[k]
            mm = re.match(r'^func\s+([A-Za-z_0-9]+)\s*\(([\s\S]*)\)\s*(->\s*([^:]+))?:\s*$', sig)
            if not mm:
                report.append(f'{nm}: could not parse signature, no forwarder!')
                continue
            params = [p.strip() for p in mm.group(2).replace('\n', ' ').split(',') if p.strip()]
            pnames = [re.match(r'([A-Za-z_0-9]+)', p).group(1) for p in params]
            ret = (mm.group(4) or '').strip()
            is_coroutine = re.search(r'\bawait\b', body) is not None
            call = f'{field}.{nm}({", ".join(pnames)})'
            if is_coroutine:
                call = 'await ' + call
            line = ('return ' + call) if ret and ret != 'void' else call
            forwarders.append(f'{sig}\n\t{line}')
    # host: remove the moved span, append forwarders section
    new_lines = [l for k, l in enumerate(lines[:span_start]) if k not in drop] + lines[span_end:]
    while new_lines and new_lines[-1].strip() == '':
        new_lines.pop()
    section = f'\n\n# --- {mod_cls} entry points (bodies in {os.path.basename(mod_path)}) ' + '-' * 20 + '\n'
    new_host = '\n'.join(new_lines) + section + '\n' + '\n\n\n'.join(forwarders) + '\n'
    header = (f'class_name {mod_cls}\nextends RefCounted\n## Moved out of {os.path.basename(host_path)} '
              f'({host_cls}): see ARCHITECTURE.md.\n\nvar {ctx}: {host_cls}\n'
              + ('\n' + '\n'.join(moved_var_text) + '\n' if moved_var_text else '')
              + f'\n\nfunc _init(host: {host_cls}) -> void:\n\t{ctx} = host\n')
    module = header + '\n\n' + '\n\n\n'.join(bodies) + '\n'
    rep_path = mod_path + '.report.txt'
    print(f'moved {len(sel)} funcs ({span_end - span_start} lines), {len(own_vars)} vars {sorted(own_vars)}, {len(forwarders)} forwarders')
    if not dry:
        open(host_path, 'w', encoding='utf-8', newline='').write(new_host)
        open(mod_path, 'w', encoding='utf-8', newline='').write(module)
    open(os.path.join(os.environ.get('TEMP', '/tmp'), os.path.basename(rep_path)), 'w', encoding='utf-8').write('\n'.join(sorted(set(report))))
    print('\n'.join(sorted(set(r for r in report if 'inherited' not in r and 'self ->' not in r)))[:6000])
    print('--- inherited/self:')
    print('\n'.join(sorted(set(r.split(': ', 1)[1] for r in report if 'inherited' in r or 'self ->' in r))))


main()
