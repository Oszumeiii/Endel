import {chromium} from 'playwright';
import fs from 'node:fs/promises';
import path from 'node:path';
import {createHash} from 'node:crypto';
import {fileURLToPath, pathToFileURL} from 'node:url';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const config=JSON.parse(await fs.readFile(path.join(root,'pomodoro.design.json'),'utf8'));
const template=await fs.readFile(path.join(root,'source/pomodoro-marketing.html'),'utf8');
const esc=x=>String(x).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
await fs.mkdir(path.join(root,config.output),{recursive:true});
const browser=await chromium.launch({headless:true});
const manifest={app:config.app,platform:config.platform,locale:config.locale,size:[config.width,config.height],files:[]};
try {
  for(const [index,slide] of config.slides.entries()) {
    const values={...config,...slide,total:String(config.slides.length).padStart(2,'0'),number:String(index+1).padStart(2,'0'),headline:slide.headline.map(line=>`<span>${esc(line)}</span>`).join('')};
    const slideTemplate=slide.template?await fs.readFile(path.join(root,'source',slide.template),'utf8'):template;
    const html=slideTemplate.replace(/{{(\w+)}}/g,(_,key)=>key==='headline'?values[key]:esc(values[key]));
    const htmlPath=path.join(root,'source',slide.id+'.html');
    await fs.writeFile(htmlPath,html);
    const page=await browser.newPage({viewport:{width:440,height:956},deviceScaleFactor:3});
    const errors=[];
    page.on('pageerror',e=>errors.push(e.message));
    await page.goto(pathToFileURL(htmlPath).href,{waitUntil:'networkidle'});
    await page.evaluate(async()=>{await document.fonts.ready;await Promise.all([...document.images].map(img=>img.decode()));});
    const layout=await page.evaluate(()=>{
      const bad=[];
      for(const el of document.querySelectorAll('[data-check]')){
        const r=el.getBoundingClientRect();
        if(r.left<0||r.top<0||r.right>440.5||r.bottom>956.5)bad.push(el.className+' outside canvas');
        if(el.matches('.copy,footer,h1')&&el.scrollWidth>el.clientWidth+1)bad.push(el.className+' text overflow');
      }
      const img=document.querySelector('.app-ui');
      for(const el of document.querySelectorAll('h1 span,p')) {if(el.scrollWidth>el.clientWidth+1)bad.push(el.tagName+' text overflow');}
      return {bad,natural:img?[img.naturalWidth,img.naturalHeight]:null,rendered:img?[img.clientWidth,img.clientHeight]:null};
    });
    if(errors.length||layout.bad.length)throw Error(JSON.stringify({errors,layout}));
    const filename=slide.id+'.png';
    await page.screenshot({path:path.join(root,config.output,filename),type:'png',omitBackground:false,animations:'disabled'});
    const captureSha256=slide.capture?createHash('sha256').update(await fs.readFile(path.join(root,'captures',slide.capture))).digest('hex'):null;
    manifest.files.push({filename,capture:slide.capture,captureSha256,headline:slide.headline.join(' '),...layout});
    console.log(`Rendered ${filename}`);
    await page.close();
  }
  await fs.writeFile(path.join(root,config.output,'render-manifest.json'),JSON.stringify(manifest,null,2));
} finally {await browser.close();}
