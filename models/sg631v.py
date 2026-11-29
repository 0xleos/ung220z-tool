#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""联通 SG631V

家族：**未知**（未找到公开资料，无法确定是烽火/中兴/创维）
用法：python3 models/sg631v.py -H 192.168.1.1

本入口只做指纹探测，输出 Server 头与页面特征后给出建议命令：
  * 命中 fiberhome → 用 ontkit fiberhome -m <MAC>
  * 命中 zte        → 用 ontkit zte -p 8080
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from ontkit.cli import main

if __name__ == "__main__":
    print("SG631V 的固件家族未知，先做指纹探测：")
    sys.exit(main(["probe"] + sys.argv[1:]))
