"""Captures a sequence of screenshots from VICE through its remote monitor and
builds an animated GIF (or keeps single frames).

    python tools/capture.py program.prg output.gif --skip 600 --frames 240 [--every 4]
                            [--keep N:file.png ...] [--crop]

The program is started in VICE; a breakpoint on the music interrupt ($08F0, 60
times a second) is used as a clock: after --skip interrupts a screenshot is
taken every --every interrupts. --keep saves frame N also as a PNG. Requires
Pillow. VICE is closed at the end.
"""
import argparse
import os
import socket
import subprocess
import sys
import tempfile
import time

from PIL import Image

VICE_BIN = os.environ.get("VICE_BIN", r"D:\App\GTK3VICE-win64\bin")
PORT = 6510
CLOCK = 0x08F0


class Monitor:
    def __init__(self):
        for _ in range(100):
            try:
                self.s = socket.create_connection(("127.0.0.1", PORT), timeout=60)
                break
            except OSError:
                time.sleep(0.2)
        else:
            sys.exit("ERROR: cannot connect to the VICE monitor")
        self.buf = b""

    def cmd(self, text, wait=True):
        self.s.sendall(text.encode() + b"\n")
        return self.prompt() if wait else ""

    def drain(self):
        # entering the monitor prints the prompt more than once: wait and discard
        self.s.sendall(b"\n")
        time.sleep(1.5)
        self.s.settimeout(0.5)
        try:
            while self.s.recv(4096):
                pass
        except OSError:
            pass
        self.s.settimeout(60)
        self.buf = b""

    def prompt(self):
        # the monitor prompt looks like "(C:$08f0) "
        while True:
            i = self.buf.find(b"(C:$")
            if i >= 0 and self.buf.find(b") ", i) >= 0:
                j = self.buf.find(b") ", i) + 2
                out, self.buf = self.buf[:j], self.buf[j:]
                return out.decode(errors="replace")
            data = self.s.recv(4096)
            if not data:
                sys.exit("ERROR: VICE closed the connection")
            self.buf += data


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("program")
    ap.add_argument("output")
    ap.add_argument("--skip", type=int, default=600)
    ap.add_argument("--frames", type=int, default=120)
    ap.add_argument("--every", type=int, default=4)
    ap.add_argument("--keep", action="append", default=[])
    ap.add_argument("--crop", action="store_true", help="cut most of the border")
    args = ap.parse_args()

    tmp = tempfile.mkdtemp(prefix="duelcap")
    vice = subprocess.Popen([os.path.join(VICE_BIN, "x64sc.exe"), "-default", "+sound",
                             "-remotemonitor", "-autostartprgmode", "1", "-autostart",
                             os.path.abspath(args.program)],
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        mon = Monitor()
        mon.drain()
        mon.cmd("break exec %04x" % CLOCK)
        files = []
        for n in range(args.frames):
            count = args.skip if n == 0 else args.every
            if count > 1:
                mon.cmd("ignore 1 %x" % (count - 1))     # the monitor reads numbers as hex
            mon.cmd("g", wait=False)
            mon.prompt()
            name = os.path.join(tmp, "f%04d.png" % n)
            mon.cmd('screenshot "%s" 2' % name.replace("\\", "/"))
            files.append(name)
        mon.cmd("quit", wait=False)
    finally:
        time.sleep(0.5)
        vice.kill()

    frames = [Image.open(f).convert("RGB") for f in files]
    if args.crop:
        w, h = frames[0].size
        box = ((w - 320) // 2 - 16, (h - 200) // 2 - 16, (w + 320) // 2 + 16, (h + 200) // 2 + 16)
        frames = [f.crop(box) for f in frames]
    for k in args.keep:
        n, name = k.split(":", 1)
        frames[int(n)].save(name)
    if args.output.lower().endswith(".gif"):
        pal = frames[0].quantize(colors=16, dither=Image.Dither.NONE)
        frames = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in frames]
        frames[0].save(args.output, save_all=True, append_images=frames[1:], loop=0,
                       duration=round(args.every * 1000 / 60), optimize=False)
    else:
        frames[-1].save(args.output)
    print("OK: %s, %d frames %dx%d" % (args.output, len(frames), *frames[0].size))


if __name__ == "__main__":
    main()
