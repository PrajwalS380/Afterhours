#!/usr/bin/env python3
"""Stands between one phone and the server and makes the line bad at the very moment the phone asks for it (AD-6).
bad_line.py <port for the phone> <port of the server> <port for orders> <process of the server>
Orders, one UDP packet each: "late 0.8" keeps what comes, both ways, and lets all of it go at the end, as a phone in a lift;
"lost 0.8" throws it away, as a tunnel; "halt 0.8" stops the server itself."""
import os
import select
import signal
import socket
import sys
import time

listen, server, orders, pid = (int(x) for x in sys.argv[1:5])


def sock(port):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.bind(("127.0.0.1", port))
    return s


front, back, order = sock(listen), sock(0), sock(orders)
phone = None
mode, until, kept = "", 0.0, []
while True:
    wait = max(until - time.monotonic(), 0.0) if mode else 1.0
    ready = select.select([front, back, order], [], [], wait)[0]
    if mode and time.monotonic() >= until:
        if mode == "halt":
            os.kill(pid, signal.SIGCONT)
        for to_server, data in kept:
            (back.sendto(data, ("127.0.0.1", server)) if to_server else front.sendto(data, phone))
        mode, kept = "", []
    for s in ready:
        try:
            data, who = s.recvfrom(65536)
        except OSError:
            continue
        if s is order:
            mode, seconds = data.decode().split()
            until = time.monotonic() + float(seconds)
            if mode == "halt":
                os.kill(pid, signal.SIGSTOP)
            continue
        if s is front:
            phone = who
        elif phone is None:
            continue
        if mode == "late":
            kept.append((s is front, data))
        elif mode != "lost":
            (back.sendto(data, ("127.0.0.1", server)) if s is front else front.sendto(data, phone))
