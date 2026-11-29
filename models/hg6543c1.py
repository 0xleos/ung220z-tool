#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""烽火 HG6543C1

家族：烽火（FiberHome）
默认端口：8080
用法：python3 models/hg6543c1.py -H 192.168.1.1 -m AA:BB:CC:DD:EE:FF

流程：/cgi-bin/telnetenable.cgi?telnetenable=1&key=<MAC> → admin/Fh@<MAC后6位>
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from models._base import run

if __name__ == "__main__":
    sys.exit(run("fiberhome", 8080))
