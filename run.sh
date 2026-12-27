#!/bin/bash
adb install -r -g Ofoq.apk | tail -1
unzip -qo Ofoq.apk assets/index.html -d x; cp x/assets/index.html .; [ $1 = bis ] && python3 variants.py $2
timeout 420 node ${1}.js
