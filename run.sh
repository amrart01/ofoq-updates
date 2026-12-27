#!/bin/bash
adb install -r -g Ofoq.apk | tail -1
unzip -qo Ofoq.apk assets/index.html -d x; cp x/assets/index.html .; python3 variants.py
node probe.js $1
