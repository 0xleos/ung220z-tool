#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""GS3202

中兴 + 吉比特（移动）
家族：中兴（ZTE），走 ontkit zte 引擎
默认端口：8080
用法：python3 models/gs3202.py -H 192.168.1.1 --mode factory --enable-telnet
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from models._base import run

if __name__ == "__main__":
    sys.exit(run("zte", 8080))
