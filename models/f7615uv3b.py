#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""ZXHN F7615UV3b

中兴 F7615U 系列（联通定制），webFac 工厂模式
家族：中兴（ZTE），走 ontkit zte 引擎
默认端口：8080
用法：python3 models/f7615uv3b.py -H 192.168.1.1 --mode factory --enable-telnet
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from models._base import run

if __name__ == "__main__":
    sys.exit(run("zte", 8080))
