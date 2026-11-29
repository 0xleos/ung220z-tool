#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""ZXHN F650

中兴（天翼网关，80 为 LuCI、8080 为原生界面）
家族：中兴（ZTE），走 ontkit zte 引擎
默认端口：8080
用法：python3 models/f650.py -H 192.168.1.1 --mode factory --enable-telnet
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from models._base import run

if __name__ == "__main__":
    sys.exit(run("zte", 8080))
