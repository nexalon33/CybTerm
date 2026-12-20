"""Ctrl+клик по пути к файлу в выводе: открыть файл в nano на нужной строке.

Понимает: File "x.py", line 42 (Python), x.py:42[:7] (grep -n, gcc, pytest), просто путь к файлу.
"""
import os
import re

from kittens.tui.handler import result_handler

PATTERNS = [
    re.compile(r'File "(?P<path>[^"]+)", line (?P<line>\d+)'),
    re.compile(r'(?P<path>[\w.~/+@-]*[\w~/+@-]):(?P<line>\d+)(?::\d+)?'),
    re.compile(r'(?P<path>[\w.~/+@-]+)'),
]


def _resolve(path, cwd):
    path = os.path.expanduser(path)
    if not os.path.isabs(path) and cwd:
        path = os.path.join(cwd, path)
    return path if os.path.isfile(path) else None


def find_target(text, col, cwd):
    """Ищет путь под курсором (col), иначе ближайший к нему на строке. Возвращает (path, line)."""
    best = None
    for pat in PATTERNS:
        for m in pat.finditer(text):
            path = _resolve(m.group('path'), cwd)
            if not path:
                continue
            line = int(m.groupdict().get('line') or 0)
            dist = 0 if m.start() <= col < m.end() else min(abs(col - m.start()), abs(col - m.end()))
            if best is None or dist < best[0]:
                best = (dist, path, line)
        if best is not None and best[0] == 0:
            break
    return (best[1], best[2]) if best else (None, 0)


def main(args):
    pass


@result_handler(no_ui=True)
def handle_result(args, answer, target_window_id, boss):
    w = boss.window_id_map.get(target_window_id)
    if w is None:
        return
    pos = w.current_mouse_position()
    if pos is None:
        return
    text = str(w.screen.visual_line(pos['cell_y'] if isinstance(pos, dict) else pos.cell_y) or '')
    col = pos['cell_x'] if isinstance(pos, dict) else pos.cell_x
    cwd = w.cwd_of_child
    path, line = find_target(text, col, cwd)
    if not path:
        return
    cmd = ['nano'] + ([f'+{line}'] if line else []) + [path]
    boss.launch('--type=overlay', '--var', 'cyb_app=nano', '--cwd', cwd or os.path.dirname(path), *cmd)
