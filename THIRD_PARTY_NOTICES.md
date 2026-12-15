TeXTap includes MathJax 3.2.2, copyright MathJax contributors, distributed under
Apache License 2.0. The complete upstream license and notices are preserved in
Sources/TeXTap/Resources/MathJax/LICENSE and shipped in the app resource bundle.

Source: https://github.com/mathjax/MathJax/tree/3.2.2
Asset: npm mathjax@3.2.2, package/es5/tex-svg-full.js (unmodified).
SHA-256: a4354ff94fd868aea0cc6eaaa79a57fda0588646fc46ee3700a349ee0a11cbe6

To reproduce: run `npm pack mathjax@3.2.2`, extract the asset and LICENSE, then
run `python3 scripts/validate.py`. npm is only needed for deliberate asset
updates. Building and running TeXTap need no npm packages or network access.
