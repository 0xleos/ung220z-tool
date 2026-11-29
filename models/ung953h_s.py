#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""九联 UNG953H-S / UNG953H1-S（中国移动，HSAN webcmcc 框架）

家族：HSAN（boa/aoaform .cgi + 会话 DH 密钥），与 UNG220Z 的 .gch 完全不同
用法：python3 models/ung953h_s.py -i 192.168.1.1 [--verify]

原理：POST /boaform/web_gen_dh_key.cgi 取 auc_private 作为 AES-256 密钥，
      再用它解 web_query_user_show.cgi 回显的账号口令。
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import ung953h1  # noqa: E402

if __name__ == "__main__":
    sys.argv = ["ung953h1.py"] + sys.argv[1:]
    sys.exit(ung953h1.main())
