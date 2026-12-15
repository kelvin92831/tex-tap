#!/usr/bin/env python3
"""Portable bundle integrity and security policy checks; no macOS SDK required."""
import hashlib
import plistlib
import shlex
from pathlib import Path
root = Path(__file__).resolve().parent.parent
resources = root / 'Sources/TeXTap/Resources'
assert hashlib.sha256((resources / 'MathJax/tex-svg-full.js').read_bytes()).hexdigest() == 'a4354ff94fd868aea0cc6eaaa79a57fda0588646fc46ee3700a349ee0a11cbe6'
assert 'Apache License' in (resources / 'MathJax/LICENSE').read_text()
plist = plistlib.loads((root / 'TeXTap-Info.plist').read_bytes())
assert plist['LSMinimumSystemVersion'] == '13.0'
service = plist['NSServices'][0]
assert service['NSMessage'] == 'renderLaTeX'
assert service['NSMenuItem']['default'] == 'Render LaTeX'
assert 'NSReturnTypes' not in service
assert plist['CFBundleIconFile'] == 'AppIcon'
assert (root / 'Assets/AppIcon.icns').read_bytes()[:4] == b'icns'
assert 'Assets/AppIcon.icns' in (root / 'scripts/build-app.sh').read_text()
html = (resources / 'index.html').read_text()
for directive in ["default-src 'none'", "connect-src 'none'", "script-src 'self'", "base-uri 'none'"]:
    assert directive in html
import re
for src in re.findall(r'<script src="([^"]+)"', html):
    assert '://' not in src and (resources / src).is_file()
js = (resources / 'renderer.js').read_text()
assert "packages: ['base', 'ams', 'newcommand', 'noundefined']" in js
assert 'innerHTML' not in js
build_script = (root / 'scripts/build-app.sh').read_text()
lipo_checks = [shlex.split(line) for line in build_script.splitlines()
               if line.lstrip().startswith('lipo ') and '-verify_arch' in line]
assert lipo_checks == [['lipo', '$app/Contents/MacOS/TeXTap', '-verify_arch', arch] for arch in ('arm64', 'x86_64')], \
    'lipo must verify arm64 and x86_64 separately, with the app binary before -verify_arch'
print('PASS: MathJax checksum/license, Services plist, app icon, local script assets, CSP, package allowlist and lipo verification syntax')
