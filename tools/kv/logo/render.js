// node tools/kv/logo/render.js <folder with the svgs> name:size … → name_size.png, with a clear background
const { chromium } = require('playwright'); const fs = require('fs');
(async () => {
  const [dir, ...jobs] = process.argv.slice(2);
  const b = await chromium.launch();
  for (const j of jobs) {
    const [name, size] = j.split(':'); const n = +size;
    const p = await b.newPage({ viewport: { width: n, height: n } });
    await p.setContent(`<style>*{margin:0}svg{display:block;width:${n}px;height:${n}px}</style>` + fs.readFileSync(`${dir}/${name}.svg`, 'utf8'));
    await p.screenshot({ path: `${dir}/${name}_${n}.png`, omitBackground: true }); await p.close();
  }
  await b.close();
})();
