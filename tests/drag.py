"""Hold and drag on the test desktop, where wlrctl can only click.

Run inside the VM with Kitty's bundled Python. Speak the tiny subset of the
Wayland wlr-virtual-pointer protocol needed for an absolute left-button drag.
No device permissions, compositor configuration or extra packages needed.
"""
import sys


def drag(x, y, dx, dy, width, height):
    # +runpy executes inside a function: its locals aren't this function's globals.
    import os
    import socket
    import struct
    import time

    with socket.socket(socket.AF_UNIX) as display:
        display.settimeout(3)
        display.connect(os.path.join(os.environ['XDG_RUNTIME_DIR'], os.environ['WAYLAND_DISPLAY']))

        def send(obj, opcode, body=b''):
            display.sendall(struct.pack('=IHH', obj, opcode, 8 + len(body)) + body)

        def request(obj, opcode, *args):
            send(obj, opcode, struct.pack('=' + 'I' * len(args), *args))

        # wl_display.get_registry and sync. Wait for the registry before binding.
        request(1, 1, 2)
        request(1, 0, 3)
        name = None
        with display.makefile('rb') as stream:
            while True:
                obj, opcode, length = struct.unpack('=IHH', stream.read(8))
                body = stream.read(length - 8)
                if obj == 3:
                    break
                if obj == 2 and opcode == 0:
                    number, size = struct.unpack_from('=II', body)
                    if body[8:8 + size] == b'zwlr_virtual_pointer_manager_v1\0':
                        name = number
                        interface = body[4:8 + ((size + 3) // 4 * 4)]
        if name is None:
            raise RuntimeError('virtual pointer protocol not advertised')
        send(2, 0, struct.pack('=I', name) + interface + struct.pack('=II', 1, 4))
        request(4, 0, 0, 5)  # default seat, virtual pointer id 5

        def frame(opcode, *args):
            request(5, opcode, int(time.monotonic() * 1000) % (2 ** 32), *args)
            request(5, 4)
            time.sleep(0.035)

        frame(1, x, y, width, height)
        time.sleep(0.2)
        frame(2, 272, 1)
        try:
            for step in range(1, 15):
                frame(1, x + round(dx * step / 14), y + round(dy * step / 14), width, height)
        finally:
            frame(2, 272, 0)
