const {chromium,webkit}=require('playwright');const os=process.argv[2]||'and',th=process.argv[5]||'dark';(async()=>{const b=await (process.argv[3]==='wk'?webkit:chromium).launch();const c=await b.newContext({viewport:{width:393,height:800},deviceScaleFactor:2,hasTouch:true,isMobile:true,colorScheme:th,timezoneId:'Africa/Cairo'});
const U=(process.argv[4]||'http://localhost:8765/')+'index.html',D='/tmp/an/h_'+os+'_'+th+'_';let bad=0;const ok=(n,v,x)=>{if(!v)bad++;console.log('RES',v?'OK ':'XX ',n,v?'':JSON.stringify(x===undefined?v:x))};
await c.addInitScript((os)=>{const n=()=>{};const S=(k,d)=>{const v=localStorage.getItem('t.'+k);return v===null?d:JSON.parse(v)};window.__calls=[];
const D0=Date,off=()=>S('off',0);const ND=class extends D0{constructor(...a){a.length?super(...a):super(D0.now()+off())}static now(){return D0.now()+off()}};window.Date=ND;
const base={allowed:()=>true,takeMarks:()=>'',nativeCode:()=>S('nc',99),screenOn:()=>true,notes:()=>2,widgetCount:()=>'0,0,0',setAdhan:j=>{window.__ad=JSON.parse(j)},setReminders:j=>{window.__rem=JSON.parse(j)},restored:()=>S('restored',false),checkUpdate:u=>{__calls.push('check');const m=S('m',null);setTimeout(()=>window.ofoqUpd(JSON.stringify(m?{ok:true,type:'check',m}:{ok:false})),200)},applyUpdate:u=>{__calls.push('apply');setTimeout(()=>window.ofoqUpd(JSON.stringify(S('apok',true)?{ok:true,type:'apply'}:{ok:false})),400)},openUrl:u=>{__calls.push('url '+u)}};
if(os==='and')base.statusTop=()=>1;window.OfoqNative=new Proxy(base,{get:(o,k)=>o[k]||n});if(os==='ios'){const f=()=>document.documentElement?document.documentElement.classList.add('ios-native'):0;f();document.addEventListener('readystatechange',f);new MutationObserver(f).observe(document,{childList:true})}
let hid=false;Object.defineProperty(document,'hidden',{get:()=>hid,configurable:true});window.__h=v=>{hid=v;document.dispatchEvent(new Event('visibilitychange'))}},os);
const p=await c.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));const W=t=>p.waitForTimeout(t),E=(f,a)=>p.evaluate(f,a),LS=(k,v)=>E(([k,v])=>localStorage.setItem('t.'+k,JSON.stringify(v)),[k,v]);
const load=async(w=process.argv[3]==='wk'?5000:2700)=>{await E(()=>{window.__upg=1;sessionStorage.removeItem('ofoq.sys')}).catch(()=>{});await p.goto('about:blank');await p.goto(U);await W(w)};

const at=async(d,h,m=0)=>LS('off',await E(([d,h,m])=>{const n=new Date(Date.now()-JSON.parse(localStorage['t.off']||0));const x=new Date(n);x.setDate(x.getDate()+((d-x.getDay()+7)%7||7));x.setHours(h,m,0,0);return x-n},[d,h,m]));
const L=()=>E(()=>__ad.l.filter(x=>/^(prs|pw):[xyzka]$/.test(x[1])).map(x=>[new Date(x[0]).toString().slice(0,21),x[1].slice(-1),x[2],x[3]])),card=()=>E(()=>document.querySelector('.ofm')?.innerText||''),shot=n=>p.screenshot({path:D+n+'.png'}),btn=i=>E(i=>document.querySelectorAll('.ofm-a button')[i].click(),i);
const X0=(k,v)=>E(([k,v])=>OFOQ_X.set(k,v),[k,v]);
await p.goto(U);await W(process.argv[3]==='wk'?6000:1500);
const PT=/hib/.test(__filename)?2:/hia/.test(__filename)?1:3;let l;await E(()=>OFOQ.setMe('عمرو أحمد'));if(PT&1){// الاتنين ٨:٤٠ الصبح
await at(1,8,40);await E(()=>{OFOQ.setMe('عمرو أحمد');OFOQ_X.set('lr',0);OFOQ_X.set('his',null)});await load();
l=await L();if(os==='and'&&th==='dark')l.slice(0,30).forEach(x=>console.log('RES',x.join(' | ')));
ok('on',await E(()=>__ad.on));ok('sorted',await E(()=>__ad.l.every((x,i,a)=>!i||a[i-1][0]<=x[0])));ok('kahf 12 all fri',l.filter(x=>x[1]==='k').length===12&&l.filter(x=>x[1]==='k').every(x=>x[0].startsWith('Fri')),l.filter(x=>x[1]==='k').length);
ok('away 6',l.filter(x=>x[1]==='a').length===6,l.filter(x=>x[1]==='a').map(x=>x[0]));ok('nothing within 5 min',await E(()=>{const a=__ad.l.filter(x=>/^(prs|pw):[xyzka]$/.test(x[1]));return a.every((x,i)=>!i||x[0]-a[i-1][0]>3e5)}));
let c0=await card();ok('morning card',/أذكار الصباح/.test(c0)&&/يا عمرو/.test(c0),c0);await shot('m');await btn(0);await W(1300);ok('opens morning',await E(()=>app.dataset.on==='Library'&&live.Library.app.state.open==='m'));
await E(()=>ofoqGo('Main'));await load();ok('not twice',!(await card()),await card());
await E(()=>OFOQ_X.set('his',null));await E(()=>{const c=PAGES.Library.prototype.data().find(x=>x.id==='m');c.items.forEach(r=>OFOQ.setLeft('m'+r[3],0));live.Library.app.setState({})});await E(()=>OFOQ.mark('m'));const dn=await E(()=>OFOQ.done(0));await load();ok('done: no card '+dn,!/الصباح/.test(await card()),await card());l=await L();ok('done: no push today',!l.some(x=>x[1]==='x'&&x[0].startsWith('Mon')&&x[0]===l[0][0]));
// الضهر والمسا والليل
await at(2,13,0);await E(()=>OFOQ_X.set('lr',Date.now()+36e5*28));await load();ok('noon card',/صفحة واحدة/.test(await card()),await card());await shot('d');await btn(0);await W(1500);ok('opens mushaf',await E(()=>app.dataset.on==='Mushaf'));
await at(2,16,40);await load();ok('evening',/أذكار المساء/.test(await card()),await card());await shot('e');await btn(1);await W(500);ok('later closes',!(await card()));
await at(2,22,10);await load();ok('night',/النوم/.test(await card())||/قبل النوم/.test(await card()),await card());await shot('n');
}if(PT&2){// غياب
await at(3,17,0);await E(()=>{OFOQ_X.set('lr',Date.now()+JSON.parse(localStorage['t.off'])*0);});await E(()=>{const o=JSON.parse(localStorage['t.off']);const real=Date.now()-0;});await load();
await E(()=>{OFOQ_X.set('mq',null);OFOQ_X.set('azp',null);OFOQ_X.set('lr',Date.now()-3.2*864e5);OFOQ_X.set('lrd',OFOQ.day()+OFOQ.done(0)+(OFOQ.stats().beads?'b':''));const o=JSON.parse(localStorage['ofoq.v1']);delete o.lt;localStorage['ofoq.v1']=JSON.stringify(o)});await load();
ok('away card',/٣ أيام/.test(await card()),await card());await shot('a');l=await L();ok('away push tonight',l[0]&&l.find(x=>x[1]==='a')[0].startsWith('Wed'),l.slice(0,2));await E(()=>document.querySelector('.ofm-l').click());await W(1500);ok('alt opens mushaf',await E(()=>app.dataset.on==='Mushaf'));
await E(()=>ofoqGo('Mushaf').jump(2,5));await W(2500);await E(()=>__h(true));l=await L();ok('reading resets away',!l.find(x=>x[1]==='a')[0].startsWith('Wed'),l.find(x=>x[1]==='a'));await E(()=>__h(false));
// الجمعة
await at(5,12,50);await load();ok('friday card',/الكهف/.test(await card()),await card());await shot('k');await btn(0);await W(3000);ok('opens kahf',await E(()=>app.dataset.on==='Mushaf'&&live.Mushaf.app.state.s===18));
await E(()=>{live.Mushaf.app.coach=()=>{};ofoqGo('Mushaf').jump(18,40)});await W(2500);await E(()=>__h(true));l=await L();const fk=l.filter(x=>x[1]==='k');ok('partial text',/كمّل/.test(fk[0][2]),fk[0]);console.log('RES',fk[0].join(' | '));await E(()=>__h(false));
await at(5,15,40);await load();ok('partial card',/نكمّل/.test(await card()),await card());await shot('k2');await E(()=>document.querySelector('.ofm-l').click());await W(500);l=await L();ok('read: stops this Friday',l.filter(x=>x[1]==='k').length===9,l.filter(x=>x[1]==='k').length);
await E(()=>OFOQ_X.set('kf',null));await at(5,19,0);await load();ok('after maghrib no kahf',!/الكهف/.test(await card()),await card());
// التذكيرات شغالة: من غير تكرار
await E(()=>{const M=live.Main.app,r=M.rem();M.setRem({...r,on:true})});await W(200);const R=await E(()=>__rem);l=await L();
if(os==='ios')ok('ios swaps',R.m.on===false&&l.filter(x=>x[1]==='x').length>=6,[R.m,l.length]);else ok('and: say, no dup',!!R.say&&R.m.on&&!l.some(x=>'xyz'.includes(x[1])),l.length);
// مفاتيح
await E(()=>document.querySelector('.ofm')&&__ofm());await W(500);await E(()=>{ofoqGo('Main');live.Main.app.setState({rs:true})});await W(1100);await E(()=>[...live.Main.el.querySelectorAll('h3')].find(x=>x.textContent==='رسايل أفق').scrollIntoView({block:'start'}));await W(500);await shot('set');
await E(()=>['ترحيب حسب الوقت','لما تغيب عن القراءة','سورة الكهف يوم الجمعة'].forEach(x=>live.Main.el.querySelector('[aria-label="'+x+'"]').click()));await W(300);l=await L();ok('all off',l.length===0&&!(await E(()=>__rem.say)),l.length);
await E(()=>[...live.Main.el.querySelectorAll('.tryb')].find(b=>/جرّب رسالة/.test(b.textContent)).click());await W(200);l=await L();ok('try sends one',l.length===1,l);
// فتح من الإشعار
await E(()=>{OFOQ_HI.flip('d');OFOQ_HI.flip('a');OFOQ_HI.flip('k');live.Main.app.setState({rs:false})});await load(800);await E(()=>ofoqOpen('o:a'));await W(2600);ok('tap away -> card',!!(await card()));
await load(800);await E(()=>ofoqOpen('o:y'));await W(2600);ok('tap evening -> section, no card',await E(()=>app.dataset.on==='Library'&&live.Library.app.state.open==='e'&&!document.querySelector('.ofm')));
await load(800);await E(()=>ofoqOpen('o:k'));await W(2600);ok('tap kahf',await E(()=>app.dataset.on==='Mushaf'&&live.Mushaf.app.state.s===18));
}console.log('RES bad='+bad,'errs',errs.length,errs.slice(0,3));await b.close()})();
