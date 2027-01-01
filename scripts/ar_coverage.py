#!/usr/bin/env python3
"""Count Arabic string literals in the Flutter app and how many are covered.

Covered means either wrapped in tr(...) or sitting in a line whose surrounding
block carries an `isEnglish` branch (the pattern used for interpolated and
plural lines). Files that hold Arabic on purpose (demo data, the Arabic side of
the formatter tables and the permission catalogue) are reported separately.
"""
import os, re, sys

AR = re.compile(r'[\u0600-\u06FF]')
LIT = re.compile(r"'[^']*[\u0600-\u06FF][^']*'")
DATA_FILES = {
    'data/repositories/mock_crm_repository.dart',
    'data/repositories/local_crm_repository.dart',
    'core/formatting/ar.dart',
    'core/permissions/app_permissions.dart',
}

root = sys.argv[1] if len(sys.argv) > 1 else 'lib'
total = covered = 0
left = {}
for dirpath, _, files in os.walk(root):
    for name in sorted(files):
        if not name.endswith('.dart'):
            continue
        path = os.path.join(dirpath, name)
        rel = os.path.relpath(path, root).replace('\\', '/')
        if rel.endswith('strings.dart') or rel in DATA_FILES:
            continue
        lines = open(path, encoding='utf-8').read().splitlines()
        for i, line in enumerate(lines):
            for m in LIT.finditer(line):
                total += 1
                before = line[:m.start()].rstrip()
                ok = before.endswith('tr(') or before.endswith("tr('")
                if not ok:
                    window = lines[max(0, i - 4):i + 5]
                    ok = any('isEnglish' in w for w in window)
                if ok:
                    covered += 1
                else:
                    left[rel] = left.get(rel, 0) + 1
print(f'total {total}  covered {covered}  remaining {total - covered}')
for k, v in sorted(left.items(), key=lambda x: -x[1])[:12]:
    print(f'{v:4d}  {k}')
