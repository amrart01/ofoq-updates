import sys
s=open('index.html',encoding='utf8').read(); A='*,*::before,*::after'
css=lambda c:s.replace('</head>','<style>'+c+'</style></head>',1)
R=lambda p:A+'{'+p+'}'
V=dict(
base='',
noblur=R('backdrop-filter:none!important;-webkit-backdrop-filter:none!important;filter:none!important'),
nomask=R('mask:none!important;-webkit-mask:none!important;clip-path:none!important'),
nocloud='.cl{display:none!important}',
noshadow=R('box-shadow:none!important;text-shadow:none!important'),
nobg=R('background-image:none!important'),
no3d=R('will-change:auto!important;transform-style:flat!important;perspective:none!important'),
noblend=R('mix-blend-mode:normal!important'),
noradius=R('border-radius:0!important'),
noanim=R('animation:none!important;transition:none!important'),
nobar='#bar{display:none!important}', notop='#top{display:none!important}',
nocanvas='canvas{display:none!important}', nosvg='svg{display:none!important}', noimg='img{display:none!important}',
nomain='#app>main{display:none!important}', notext=R('color:transparent!important'), noopacity=R('opacity:1!important'),
)
V['none']=V['noblur']+V['nomask']+V['noshadow']+V['nobg']+V['noblend']+V['noradius']+V['nocanvas']+V['no3d']
V['bgonly']=V['noblur']+V['nomask']+V['noshadow']+V['noblend']+V['noradius']+V['nocanvas']+V['no3d']
k,n=map(int,sys.argv[1].split('/'))
for i,(a,v) in enumerate(V.items()):
  if i%n==k or a=='base': open('v_%02d%s.html'%(i,a),'w',encoding='utf8').write(css(v) if v else s)
