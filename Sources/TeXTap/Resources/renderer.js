"use strict";
window.MathJax = {
  loader: {load: []},
  startup: {typeset: false},
  options: {enableMenu: false},
  tex: {
    packages: ['base', 'ams', 'newcommand', 'noundefined'],
    maxBuffer: 16384, maxMacros: 1000,
    formatError: () => { throw new Error('Invalid TeX'); }
  },
  svg: {fontCache: 'none'}
};
window.renderFormula = async function (tex) {
  try {
    await MathJax.startup.promise;
    // Only a fixed package allowlist is enabled. No autoload, require, html or URL macros.
    MathJax.texReset();
    const node = MathJax.tex2svg(tex, {display: true});
    if (node.querySelector('[data-mjx-error], merror') || node.textContent.includes('\\')) throw Error();
    const host = document.getElementById('math');
    host.replaceChildren(node);
    const svg = node.querySelector('svg');
    if (!svg) throw Error();
    const bounds = svg.getBoundingClientRect();
    const width = Math.ceil(bounds.width), height = Math.ceil(bounds.height);
    if (!width || !height || width > 4096 || height > 4096) throw Error();
    svg.setAttribute('xmlns', 'http://www.w3.org/2000/svg');
    svg.setAttribute('width', String(width)); svg.setAttribute('height', String(height));
    svg.setAttribute('style', 'color:black');
    const serialized = new XMLSerializer().serializeToString(svg);
    const img = new Image();
    const loaded = new Promise((resolve, reject) => { img.onload = resolve; img.onerror = reject; });
    img.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(serialized);
    await loaded;
    const canvas = document.createElement('canvas');
    canvas.width = (width + 32) * 2; canvas.height = (height + 32) * 2;
    const ctx = canvas.getContext('2d');
    ctx.scale(2, 2); ctx.drawImage(img, 16, 16, width, height);
    return canvas.toDataURL('image/png').split(',')[1];
  } catch (_) { throw new Error('Unable to render math fragment'); }
};
