"""The files of the library that a theorem needs.

    python3 files.py KEY ...            counts them and stops when one of them needs a package other than Mathlib
    python3 files.py --targets KEY ...  prints what "lake build" has to build
    python3 files.py --missing          prints the folders with files that are needed and not there

KEY is a key of targets.json, or of the file that TARGETS names. The files are those of openai-math/, which fetch.sh brings."""
import json, os, re, sys

ROOT = os.path.join(os.environ.get('LIBRARY', 'openai-math/lean'), '')
IMPORT = re.compile(r'(?m)^[ \t]*(?:public[ \t]+)?(?:meta[ \t]+)?import[ \t]+(?:all[ \t]+)?([^\s]+)')
FROM_LEAN = {'Init', 'Std', 'Lean', 'Lake'}


def path(module):
    return ROOT + module.replace('.', '/') + '.lean'


def needed(start, missing=None):
    """The start modules and everything they import from the library, and the names of the other packages."""
    seen, stack, outside, lines = set(), list(start), {}, 0
    while stack:
        m = stack.pop()
        if m in seen:
            continue
        seen.add(m)
        if missing is not None and not os.path.exists(path(m)):
            missing.add(m)
            continue
        with open(path(m), encoding='utf-8') as f:
            text = f.read()
        lines += text.count('\n')
        for i in IMPORT.findall(text):
            head = i.split('.')[0]
            if head == 'OAI':
                stack.append(i)
            else:
                outside.setdefault(head, set()).add(i)
    return seen, outside, lines


if __name__ == '__main__':
    keys = [a for a in sys.argv[1:] if not a.startswith('--')]
    with open(os.environ.get('TARGETS', 'targets.json'), encoding='utf-8') as f:
        nodes = {n['key']: n for n in json.load(f)['nodes']}
    if '--missing' in sys.argv:
        missing = set()
        needed([t['module'] for n in nodes.values() for t in n['theorems']], missing)
        print(' '.join(sorted({'lean/' + os.path.dirname(m.replace('.', '/')) for m in missing})))
        sys.exit()
    unknown = [k for k in keys if k not in nodes]
    if unknown or not keys:
        sys.exit('keys: ' + ' '.join(nodes))
    start = list(dict.fromkeys(t['module'] for k in keys for t in nodes[k]['theorems']))
    if '--targets' in sys.argv:
        print(' '.join('+' + m for m in start))
        sys.exit()
    seen, outside, lines = needed(start)
    print('%s files and %s lines of the library for: %s' % (format(len(seen), ','), format(lines, ','), ', '.join(nodes[k]['title'] for k in keys)))
    print('They import %s files of Mathlib.' % format(len(outside.get('Mathlib', ())), ','))
    other = set(outside) - {'Mathlib'} - FROM_LEAN
    if other:
        sys.exit('They also need: ' + ', '.join(sorted(other)))
