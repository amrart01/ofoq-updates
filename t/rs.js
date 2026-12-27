const {chromium,webkit}=require('playwright');const os=process.argv[2]||'and',th=process.argv[5]||'dark';(async()=>{const b=await (process.argv[3]==='wk'?webkit:chromium).launch();const c=await b.newContext({viewport:{width:393,height:800},deviceScaleFactor:2,hasTouch:true,isMobile:true,colorScheme:th});
const U=(process.argv[4]||'http://localhost:8765/')+'index.html',D='/tmp/an/r_'+os+'_'+th+'_';let bad=0;const ok=(n,v,x)=>{if(!v)bad++;console.log('RES',v?'OK ':'XX ',n,v?'':JSON.stringify(x===undefined?v:x))};
await c.addInitScript((os)=>{const n=()=>{};const S=(k,d)=>{const v=localStorage.getItem('t.'+k);return v===null?d:JSON.parse(v)};window.__calls=[];
const D0=Date,off=()=>S('off',0);const ND=class extends D0{constructor(...a){a.length?super(...a):super(D0.now()+off())}static now(){return D0.now()+off()}};window.Date=ND;
const base={allowed:()=>true,takeMarks:()=>'',nativeCode:()=>S('nc',99),screenOn:()=>true,notes:()=>2,widgetCount:()=>'0,0,0',setAdhan:j=>{window.__ad=JSON.parse(j)},restored:()=>S('restored',false),checkUpdate:u=>{__calls.push('check');const m=S('m',null);setTimeout(()=>window.ofoqUpd(JSON.stringify(m?{ok:true,type:'check',m}:{ok:false})),200)},applyUpdate:u=>{__calls.push('apply');setTimeout(()=>window.ofoqUpd(JSON.stringify(S('apok',true)?{ok:true,type:'apply'}:{ok:false})),400)},openUrl:u=>{__calls.push('url '+u)}};
if(os==='and')base.statusTop=()=>1;window.OfoqNative=new Proxy(base,{get:(o,k)=>o[k]||n});if(os==='ios'){const f=()=>document.documentElement?document.documentElement.classList.add('ios-native'):0;f();document.addEventListener('readystatechange',f);new MutationObserver(f).observe(document,{childList:true})}
let hid=false;Object.defineProperty(document,'hidden',{get:()=>hid,configurable:true});window.__h=v=>{hid=v;document.dispatchEvent(new Event('visibilitychange'))}},os);
const p=await c.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));const W=t=>p.waitForTimeout(t),E=(f,a)=>p.evaluate(f,a),LS=(k,v)=>E(([k,v])=>localStorage.setItem('t.'+k,JSON.stringify(v)),[k,v]);
const load=async(w=3900)=>{await E(()=>{window.__upg=1;sessionStorage.removeItem('ofoq.sys')}).catch(()=>{});await p.goto('about:blank');await p.goto(U);await W(w)};
await p.goto(U);await W(1820);await E(()=>OFOQ_X.set('hi',{d:0,a:0,k:0}));
await LS('off',await E(()=>{const d=new Date();d.setHours(18,30,0,0);return d.getTime()-Date.now()}));await load();
ok('first open: no message',await E(()=>!document.querySelector('.ofm')));
// تكملة
await E(()=>ofoqSection('e','Main'));await W(900);ok('new section starts at top',await E(()=>live.Library.app.el.scrollTop===0));
const tap=async i=>{await E(i=>{const a=live.Library.app.el.querySelectorAll('article')[i];a.querySelector('button').click()},i);await W(182)};
const zero=(n)=>E(n=>{const c=live.Library.app.data().find(x=>x.id==='e');for(let i=0;i<n;i++)OFOQ.setLeft('e'+c.items[i][3],0);live.Library.app.setState({})},n);
await zero(5);
await E(()=>{const e=live.Library.app.el;e.scrollTop=400});await W(500);
const pic=async()=>{const B=await E(()=>{const r=live.Library.app.el.querySelector('.as-mini').getBoundingClientRect(),q=live.Library.app.el.querySelector('.as-mini'),b=q.closest('.sky').querySelector('.bk2').getBoundingClientRect();return {m:[r.x,r.y,r.width,r.height],b:[b.x,b.y,b.width,b.height],top:document.elementFromPoint(r.x+r.width/2,r.y+r.height/2)?.closest('button')===q}});return B};
const P0=await pic();ok('mini on top',P0.top,P0);
const shot=async n=>(await p.screenshot({clip:{x:P0.m[0],y:P0.m[1],width:P0.m[2],height:P0.m[3]},path:D+n+'.png'}));
for(let k=0;k<6;k++){await tap(6+k);await W(150);if(k===2)await p.screenshot({path:D+'mini.png'});await shot('b'+k);const q=await pic();if(!q.top||q.m[1]!==P0.m[1])ok('mini steady '+k,false,q)}
// الخروج
const inf=await E(()=>OFOQ_RS.last());ok('unfinished known',inf&&inf.k==='e',inf);console.log('RES',JSON.stringify(inf));
const y0=await E(()=>live.Library.app.el.scrollTop);await E(()=>__h(true));await W(300);
const ad=await E(()=>{const r=__ad.l.filter(x=>String(x[1]).startsWith('prs:'));return {on:__ad.on,r,in:r[0]&&Math.round((r[0][0]-Date.now())/1000)}});ok('one notification in a minute',ad.r.length===1&&ad.in>=58&&ad.in<=60&&ad.on,ad);console.log('RES',JSON.stringify(ad.r));
ok('still on section while hidden',await E(()=>app.dataset.on==='Library'));await E(()=>__h(false));await W(900);
ok('back in same place',await E(y=>app.dataset.on==='Library'&&live.Library.app.state.open==='e'&&Math.abs(live.Library.app.el.scrollTop-y)<2,y0));ok('cancelled',await E(()=>!__ad.l.some(x=>String(x[1]).startsWith('prs:'))));ok('no card over section',await E(()=>!document.querySelector('.ofm')));
// بعد أكتر من دقيقة، من صفحة تانية
await E(()=>ofoqGo('Weather'));await W(900);await E(()=>__h(true));await LS('off',await E(()=>JSON.parse(localStorage['t.off'])+90000));await E(()=>__h(false));await W(1400);
ok('returns to same page',await E(()=>app.dataset.on==='Weather'));ok('card on return',await E(()=>/نكمّل أذكار المساء/.test(document.querySelector('.ofm')?.textContent||'')));await p.screenshot({path:D+'card.png'});
await E(()=>[...document.querySelectorAll('.ofm-a button')][1].click());await W(500);ok('later closes',await E(()=>!document.querySelector('.ofm')&&app.dataset.on==='Weather'));
await E(()=>__h(true));ok('same place not notified twice',await E(()=>!__ad.l.some(x=>String(x[1]).startsWith('prs:'))));await E(()=>__h(false));
// مسح وفتح
await E(()=>{const c=live.Library.app.data().find(x=>x.id==='e');OFOQ.setLeft('e'+c.items[7][3],0)});await E(()=>__h(true));await load();
ok('swiped: Home',await E(()=>app.dataset.on==='Main'));ok('card on open',await E(()=>!!document.querySelector('.ofm')));await p.screenshot({path:D+'open.png'});
const nx=await E(()=>OFOQ_RS.next('e'));await E(()=>document.querySelector('.ofm-a button').click());await W(1500);
const pl=await E(n=>{const e=live.Library.app.el,a=e.querySelectorAll('article')[n],r=a.getBoundingClientRect();return {on:app.dataset.on,open:live.Library.app.state.open,n,top:Math.round(r.top),h:Math.round(r.height),st:Math.round(e.scrollTop)}},nx);ok('continue lands on current dhikr',pl.on==='Library'&&pl.open==='e'&&pl.top>120&&pl.top<230,pl);console.log('RES',JSON.stringify(pl));await p.screenshot({path:D+'cont.png'});
await E(()=>ofoqBack());await W(900);await E(()=>ofoqGo('Library').setState({open:null}));await E(()=>{ofoqGo('Main')});await W(700);await E(()=>ofoqSection('e','Main'));await W(1100);ok('reopen lands again',await E(n=>{const t=live.Library.app.el.querySelectorAll('article')[n].getBoundingClientRect().top;return t>120&&t<230},nx));
// قراية من غير عد
await E(()=>ofoqSection('u','Library'));await W(1000);await E(()=>{const e=live.Library.app.el;e.scrollTop=2600});await W(700);const s1=await E(()=>OFOQ_RS.next('u'));await E(()=>ofoqGo('Main'));await W(600);await E(()=>ofoqSection('u','Main'));await W(1820);ok('reading place without counting '+s1,s1>1&&await E(n=>{const t=live.Library.app.el.querySelectorAll('article')[n].getBoundingClientRect().top;return t>110&&t<292},s1));
// النظام قفلها
await E(()=>__h(true));await LS('restored',true);await p.goto('about:blank');await p.goto(U);await W(1800);ok('system kill restores place',await E(()=>app.dataset.on==='Library'&&live.Library.app.state.open==='u'),await E(()=>[app.dataset.on,live.Library&&live.Library.app.state.open]));await LS('restored',false);
// إشعار اتداس
await load(800);await E(()=>ofoqOpen('o:e'));await W(4000);ok('notification opens section, no card',await E(()=>app.dataset.on==='Library'&&live.Library.app.state.open==='e'&&!document.querySelector('.ofm')));
// خلص
await zero(22);await E(()=>__h(true));const l2=await E(()=>OFOQ_RS.last());ok('finished: nothing left',!l2,l2);ok('finished: no notification',await E(()=>!__ad.l.some(x=>String(x[1]).startsWith('prs:'))));await E(()=>__h(false));
// وضع الذكر الواحد
await E(()=>{OFOQ_X.set('rsf','');ofoqGo('Dhikr').open('n')});await W(900);await E(()=>{const a=live.Dhikr.app;a.put(0,0)});const d1=await E(()=>OFOQ_RS.last());ok('single mode core count',d1&&d1.k==='n'&&d1.via==='d'&&d1.left===4&&d1.n===5,d1);
// تحديث
await LS('m',{code:940,big:940,name:'١٫٣',native:99,notes:['ملاحظة أولى عن التحديث','ملاحظة تانية <b>'],apk:'https://x/Ofoq.apk'});await load();
ok('update first',await E(()=>/فيه تحديث جديد/.test(document.querySelector('.ofm')?.textContent||'')&&document.querySelectorAll('.ofm').length===1));await p.screenshot({path:D+'upd.png'});
await E(()=>[...document.querySelectorAll('.ofm-a button')][1].click());await W(1300);ok('then continue card',await E(()=>/نكمّل/.test(document.querySelector('.ofm')?.textContent||'')));
await load();ok('declined not asked again',await E(()=>!/تحديث جديد/.test(document.querySelector('.ofm')?.textContent||'')));
await LS('m',{code:941,big:941,name:'١٫٤',native:99,notes:['x']});await load();ok('newer asks again',await E(()=>/تحديث جديد/.test(document.querySelector('.ofm')?.textContent||'')));
await LS('apok',false);await E(()=>document.querySelector('.ofm-a button').click());await W(150);ok('busy locks',await E(()=>{ofoqBack();return !!document.querySelector('.ofm.in')&&document.querySelector('.ofm-a button').disabled}));await W(700);ok('failure offers retry',await E(()=>/جرّب تاني/.test(document.querySelector('.ofm').textContent)));
await LS('apok',true);await E(()=>document.querySelector('.ofm-a button').click());await W(700);ok('applied',await E(()=>/اتحدّث/.test(document.querySelector('.ofm').textContent)&&__calls.filter(x=>x==='apply').length===2));
await LS('m',{code:942,name:'٢',native:182,notes:['x'],apk:'https://x/Ofoq.apk'});await load();const bt=await E(()=>document.querySelector('.ofm-a button')?.textContent);ok('full or in-app by platform',os==='and'?/نزّل النسخة/.test(bt):/حدّث/.test(bt),bt);
await E(()=>[...document.querySelectorAll('.ofm-a button')][1].click());await W(400);await E(()=>document.querySelector('.ofm')&&__ofm());await W(500);await E(()=>ofoqGo('Settings').setState({}));await W(900);await E(()=>live.Settings.app.updGo());await W(700);ok('settings check still works',await E(()=>/avail|full/.test((live.Settings.app.state.u||{}).st)),await E(()=>live.Settings.app.state.u));
ok('no page errors',!errs.length,errs);console.log('RES done bad='+bad);await b.close()})().catch(e=>{console.log('RES CRASH',e.message);process.exit(1)})
