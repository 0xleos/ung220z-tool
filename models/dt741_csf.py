#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""创维 DT741-csf（部分资料也写作「吉比特 DT741-csf」）

家族：创维定制，Web 框架未确认（社区拆解文章多把它与创维 SK 系列并列）
用法：python3 models/dt741_csf.py -H 192.168.1.1

先探测指纹，再按提示选择引擎。
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from ontkit.cli import main

if __name__ == "__main__":
    print("DT741-csf 的固件家族未确认，先做指纹探测：")
    sys.exit(main(["probe"] + sys.argv[1:]))
