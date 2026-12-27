#!/bin/bash
adb install -r -g Ofoq.apk | tail -1
timeout 240 node ${1}.js
