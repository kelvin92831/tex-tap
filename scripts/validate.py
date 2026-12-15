#!/usr/bin/env python3
"""Portable bundle integrity and security policy checks; no macOS SDK required."""
import hashlib
import plistlib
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
html = (resources / 'index.html').read_text()
for directive in ["default-src 'none'", "connect-src 'none'", "script-src 'self'", "base-uri 'none'"]:
    assert directive in html
import re
for src in re.findall(r'<script src="([^"]+)"', html):
    assert '://' not in src and (resources / src).is_file()
js = (resources / 'renderer.js').read_text()
assert "packages: ['base', 'ams', 'newcommand', 'noundefined']" in js
assert 'innerHTML' not in js
print('PASS: MathJax checksum/license, Services plist, local script assets, CSP and package allowlist')
