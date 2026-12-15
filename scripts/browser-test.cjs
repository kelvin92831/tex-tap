// Optional portable smoke test: npm install --prefix /tmp/textap-check playwright@1.58.2
// then: NODE_PATH=/tmp/textap-check/node_modules node scripts/browser-test.cjs
const {chromium} = require('playwright');
const path = require('node:path');
const assert = require('node:assert/strict');
(async () => {
  const browser = await chromium.launch({headless: true, executablePath: process.env.CHROMIUM_PATH || undefined, args: ['--no-sandbox']});
  try {
    const page = await browser.newPage();
    let network = 0;
    await page.route(/^https?:/, route => { network++; return route.abort(); });
    const load = () => page.goto('file://' + path.resolve('Sources/TeXTap/Resources/index.html'));
    await load();
    for (const tex of ['x^2', String.raw`\frac{a}{b}+\sqrt{x}`, String.raw`\begin{pmatrix}a&b\\c&d\end{pmatrix}`]) {
      const output = await page.evaluate(tex => renderFormula(tex), tex);
      assert.equal(Buffer.from(output, 'base64').subarray(0,8).toString('hex'), '89504e470d0a1a0a');
    }
    for (const tex of [String.raw`\frac{`, String.raw`\unknowncommand{x}`, String.raw`\href{https://example.com}{x}`, String.raw`\require{html}`, String.raw`\begin{document}x\end{document}`]) {
      await load();
      const rejected = await page.evaluate(async tex => {try {await renderFormula(tex); return false;} catch {return true;}}, tex);
      assert.ok(rejected, 'invalid/unsafe input must fail');
    }
    await load();
    await page.evaluate(tex => renderFormula(tex), String.raw`\text{'; window.injected = true; '}`);
    assert.equal(await page.evaluate(() => typeof window.injected), 'undefined');
    const pixels = await page.evaluate(async () => {
      const data = await renderFormula('x^2');
      const img = new Image();
      img.src = 'data:image/png;base64,' + data; await img.decode();
      const c = document.createElement('canvas'); c.width=img.width;c.height=img.height;
      const ctx=c.getContext('2d');ctx.drawImage(img,0,0);
      const p=ctx.getImageData(0,0,c.width,c.height).data;
      return {corner:p[3], ink:p.some((v,i)=>i%4===3 && v>128), black:p.every((v,i)=>i%4===3 || v===0)};
    });
    assert.deepEqual(pixels, {corner:0,ink:true,black:true});
    assert.equal(network, 0);
    console.log('PASS: actual bundled MathJax PNG output, invalid/unsafe TeX rejection, injection isolation, transparent padding, black pixels, zero network requests (Chromium; not WebKit)');
  } finally { await browser.close(); }
})().catch(error => { console.error(error); process.exitCode=1; });
