"""Умные Ctrl+C и Ctrl+F: работают одинаково удобно и в терминале, и в nano."""
import os

from kittens.tui.handler import result_handler


def _is_nano(w) -> bool:
    if w.user_vars.get('cyb_app') == 'nano':
        return True
    try:
        procs = w.child.foreground_processes
    except Exception:
        procs = []
    for p in procs:
        cmd = p.get('cmdline') or []
        if cmd and os.path.basename(cmd[0]).lstrip('-') in ('nano', 'rnano'):
            return True
    return False


def main(args):
    pass


@result_handler(no_ui=True)
def handle_result(args, answer, target_window_id, boss):
    w = boss.window_id_map.get(target_window_id)
    if w is None:
        return
    action = args[1] if len(args) > 1 else ''
    if action == 'copy':
        if w.has_selection():
            w.copy_to_clipboard()
            w.clear_selection()
        elif _is_nano(w):
            w.write_to_child(b'\x03')
        else:
            w.copy_to_clipboard()
    elif action == 'find':
        if _is_nano(w):
            w.write_to_child(b'\x06')
        else:
            w.search_scrollback()
