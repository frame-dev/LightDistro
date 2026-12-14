#!/usr/bin/env python3
"""Send one JSON QMP command to a disposable test VM (developer helper)."""
import json
import socket
import sys


def execute(path, command, arguments=None):
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as connection:
        connection.settimeout(30)
        connection.connect(path)
        stream = connection.makefile('rwb', buffering=0)
        json.loads(stream.readline())
        for name, args in [('qmp_capabilities', {}), (command, arguments or {})]:
            stream.write((json.dumps({'execute': name, 'arguments': args}) + '\n').encode())
            while True:
                response = json.loads(stream.readline())
                if 'error' in response:
                    raise RuntimeError(response['error'])
                if 'return' in response:
                    break
        return response['return']


if __name__ == '__main__':
    print(json.dumps(execute(sys.argv[1], sys.argv[2], json.loads(sys.argv[3]) if len(sys.argv) > 3 else {})))
