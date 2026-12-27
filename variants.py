import sys,re
s=open('index.html',encoding='utf8').read(); css=lambda c:s.replace('</head>','<style>'+c+'</style></head>',1)
V={'base':s,
'noblur':css('*,*::before,*::after{backdrop-filter:none!important;-webkit-backdrop-filter:none!important;filter:none!important}'),
'nomask':css('*,*::before,*::after{mask:none!important;-webkit-mask:none!important}'),
'nowc':css('*,*::before,*::after{will-change:auto!important}'),
'nocloud':css('.cl{display:none!important}'),
'nocanvas':css('canvas{display:none!important}'),
'noshadow':css('*,*::before,*::after{box-shadow:none!important;text-shadow:none!important}'),
'nosvgbg':css('*,*::before,*::after{background-image:none!important}'),
}
V['none']=css('*,*::before,*::after{mask:none!important;-webkit-mask:none!important;will-change:auto!important;filter:none!important;backdrop-filter:none!important;box-shadow:none!important;background-image:none!important;animation:none!important}canvas,.cl{display:none!important}')
for k,v in V.items(): open('v_'+k+'.html','w',encoding='utf8').write(v)
