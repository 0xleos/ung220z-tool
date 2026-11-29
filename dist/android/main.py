# -*- coding: utf-8 -*-
"""Android 端（Kivy）入口：填写光猫地址/账号/口令，调用 ung220z.main()。"""
import contextlib
import io
import sys
import threading

from kivy.app import App
from kivy.clock import Clock
from kivy.uix.boxlayout import BoxLayout
from kivy.uix.button import Button
from kivy.uix.gridlayout import GridLayout
from kivy.uix.label import Label
from kivy.uix.textinput import TextInput

FONT = "12sp"


class Capture(io.TextIOBase):
    """把 print 的每一行转给 UI。"""

    def __init__(self, sink):
        self.sink = sink
        self.buf = ""

    def write(self, s):
        self.buf += s
        while "\n" in self.buf:
            line, self.buf = self.buf.split("\n", 1)
            Clock.schedule_once(lambda dt, t=line: self.sink(t), 0)
        return len(s)

    def flush(self):
        pass


class Root(BoxLayout):
    def __init__(self, **kw):
        super().__init__(orientation="vertical", padding=8, spacing=6, **kw)

        form = GridLayout(cols=2, size_hint_y=None, height="150dp", spacing=4)
        self.ip = TextInput(text="192.168.1.1", multiline=False, font_size=FONT)
        self.user = TextInput(text="user", multiline=False, font_size=FONT)
        self.pw = TextInput(password=True, multiline=False, font_size=FONT)
        for label, widget in (("光猫地址", self.ip), ("用户名", self.user), ("密码", self.pw)):
            form.add_widget(Label(text=label, font_size=FONT))
            form.add_widget(widget)
        self.add_widget(form)

        self.btn = Button(text="开始检测", size_hint_y=None, height="56dp", font_size="16sp")
        self.btn.bind(on_release=self.start)
        self.add_widget(self.btn)

        self.log = TextInput(text="", readonly=True, font_size="11sp")
        self.add_widget(self.log)

    def append(self, line):
        self.log.text += line + "\n"

    def start(self, *_):
        self.btn.disabled = True
        self.btn.text = "运行中…"
        self.log.text = ""
        threading.Thread(target=self.run_tool, daemon=True).start()

    def run_tool(self):
        try:
            import ung220z
        except Exception as e:
            self.append("导入失败：%s" % e)
            self.done()
            return

        argv = [
            "ung220z.py",
            "-i", self.ip.text.strip() or "192.168.1.1",
            "-u", self.user.text.strip() or "user",
            "-p", self.pw.text,
            "--no-browser",
        ]
        old_argv = sys.argv
        sys.argv = argv
        try:
            with contextlib.redirect_stdout(Capture(self.append)):
                rc = ung220z.main()
            self.append("\n退出码: %s" % rc)
        except Exception as e:
            self.append("异常: %s: %s" % (e.__class__.__name__, e))
        finally:
            sys.argv = old_argv
            self.done()

    def done(self):
        Clock.schedule_once(lambda dt: self.reset_btn(), 0)

    def reset_btn(self):
        self.btn.disabled = False
        self.btn.text = "开始检测"


class OntApp(App):
    def build(self):
        self.title = "光猫工具"
        return Root()


if __name__ == "__main__":
    OntApp().run()
