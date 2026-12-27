import sys,re
s=open('c.html',encoding='utf8').read()
css=lambda s,c:s.replace('</head>','<style>'+c+'</style></head>',1)
nt=re.sub(r'<rect [^>]*filter="url\(#[a-z]+\)"[^>]*/>','',s)
nt=re.sub(r'<filter id="[men]g".*?</filter>','',nt)
below='main>div>.up>div[data-mh]>div>div:nth-child(2){display:none!important}'
sheets='main>div>.up>div[data-mh]~div{display:none!important}'
hills='main .mv>svg{display:none!important}'
cv='canvas{display:none!important}'; cl='.cl{display:none!important}'
V=dict(base=s,noturb=nt,nohills=css(nt,hills),nobelow=css(nt,below),nosheets=css(nt,sheets),nocanvas=css(nt,cv),nocloudcanvas=css(nt,cv+cl),noclip=css(nt,'*{clip-path:none!important}'),
 light=css(nt,hills+below+sheets+cv+cl),hollow=css(nt,'#app>main>*{display:none!important}'),noheads=css(nt,'main .sky{display:none!important}'),
 empty='<!DOCTYPE html><html><body style="background:#123"><p style="color:#fff;font-size:40px">hello</p><script>window.ofoqGo=1</script></body></html>'+' '*120000,
 noicons=css(nt,'#app svg{display:none!important}'),nobar=css(nt,'#bar{display:none!important}'),plainfont=css(nt,'*{font-family:sans-serif!important}'))
k,n=map(int,sys.argv[1].split('/'))
for i,(a,v) in enumerate(V.items()):
  if i%n==k or a=='base': open('v_%02d%s.html'%(i,a),'w',encoding='utf8').write(v)
