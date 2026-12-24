#!/usr/bin/env python3
# Run a command in a real pseudo-terminal, follow a JSON action list, and
# print {exit, output, captures, timed_out} as one JSON object.
#
# Usage: pty-run.py <cols> <rows> <actions.json> -- <command> [args...]
# Actions: {"wait": "text", "timeout": 5000}, {"send": "text"},
#          {"sleep": 0.2}, {"resize": [cols, rows]}, {"capture": "name"}

import fcntl
import json
import os
import pty
import select
import signal
import struct
import sys
import termios
import time


def main():
    cols = int(sys.argv[1])
    rows = int(sys.argv[2])
    actions_path = sys.argv[3]
    sep = sys.argv.index("--")
    argv = sys.argv[sep + 1:]
    with open(actions_path, "r", encoding="utf-8") as handle:
        actions = json.load(handle)

    pid, fd = pty.fork()
    if pid == 0:
        os.execvp(argv[0], argv)

    def resize(c, r):
        fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", r, c, 0, 0))

    resize(cols, rows)
    output = ""
    captures = {}
    timed_out = False

    def read_some(wait):
        nonlocal output
        ready, _, _ = select.select([fd], [], [], wait)
        if not ready:
            return False
        try:
            data = os.read(fd, 65536)
        except OSError:
            return False
        if not data:
            return False
        output += data.decode("utf-8", "replace")
        return True

    def pump(seconds):
        end = time.time() + seconds
        while time.time() < end:
            read_some(min(0.05, max(0, end - time.time())))

    def child_done():
        try:
            got, status = os.waitpid(pid, os.WNOHANG)
        except ChildProcessError:
            return True, 0
        if got == pid:
            return True, os.waitstatus_to_exitcode(status)
        return False, 0

    done = False
    exit_code = 0
    for action in actions:
        if "wait" in action:
            needle = action["wait"]
            limit = float(action.get("timeout", 5000)) / 1000.0
            end = time.time() + limit
            while needle not in output:
                if time.time() > end:
                    timed_out = True
                    break
                read_some(0.05)
                done, exit_code = child_done()
                if done:
                    while read_some(0.01):
                        pass
                    break
            if timed_out:
                break
        elif "send" in action:
            os.write(fd, action["send"].encode("utf-8"))
        elif "sleep" in action:
            pump(float(action["sleep"]))
        elif "resize" in action:
            resize(int(action["resize"][0]), int(action["resize"][1]))
        elif "capture" in action:
            captures[action["capture"]] = output

    if not done:
        end = time.time() + 5
        while time.time() < end:
            done, exit_code = child_done()
            if done:
                break
            read_some(0.05)
        if not done:
            timed_out = True
            try:
                os.killpg(pid, signal.SIGKILL)
            except OSError:
                try:
                    os.kill(pid, signal.SIGKILL)
                except OSError:
                    pass
            try:
                _, status = os.waitpid(pid, 0)
                exit_code = os.waitstatus_to_exitcode(status)
            except ChildProcessError:
                exit_code = -1
    while read_some(0.01):
        pass
    try:
        os.close(fd)
    except OSError:
        pass
    print(json.dumps({
        "exit": exit_code,
        "output": output,
        "captures": captures,
        "timed_out": timed_out
    }))


if __name__ == "__main__":
    main()
