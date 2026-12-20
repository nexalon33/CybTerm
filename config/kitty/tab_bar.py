"""Верхняя панель kitty: приветствие слева, вкладки, часы с секундами справа."""
import getpass
import os
import time

from kitty.fast_data_types import Screen, add_timer, get_boss
from kitty.tab_bar import DrawData, ExtraData, TabBarData, as_rgb

CYAN = as_rgb(0x2ad4ff)
MUTED = as_rgb(0x4b5563)
GREET = as_rgb(0xf5d33b)

USER = getpass.getuser()
HOME = os.path.expanduser('~')

_timer = None
_last_sec = None


def _greeting():
    h = time.localtime().tm_hour
    if 5 <= h < 12:
        word = 'Good morning'
    elif 12 <= h < 17:
        word = 'Good afternoon'
    elif 17 <= h < 23:
        word = 'Good evening'
    else:
        word = 'Good night'
    return f'{word}, {USER}'


def _tick(timer_id):
    global _last_sec
    sec = int(time.time())
    if sec != _last_sec:
        _last_sec = sec
        tm = get_boss().active_tab_manager
        if tm is not None:
            tm.mark_tab_bar_dirty()


def _tab_name(tab):
    # Заголовок окна пустой, поэтому вкладку называем по текущей папке
    try:
        cwd = get_boss().tab_for_id(tab.tab_id).active_window.cwd_of_child
    except Exception:
        cwd = None
    if not cwd:
        return tab.title.strip() or 'tab'
    if cwd == HOME:
        return '~'
    return os.path.basename(cwd.rstrip('/')) or '/'


def _put(screen, text, fg, bold=False):
    screen.cursor.fg = fg
    screen.cursor.bold = bold
    screen.draw(text)


def draw_tab(draw_data: DrawData, screen: Screen, tab: TabBarData, before: int,
             max_title_length: int, index: int, is_last: bool,
             extra_data: ExtraData) -> int:
    global _timer
    if _timer is None:
        _timer = add_timer(_tick, 0.25, True)
    screen.cursor.bg = 0
    if index == 1:
        _put(screen, _greeting(), GREET, bold=True)
        _put(screen, '    ', MUTED)
    if not (index == 1 and is_last):
        title = _tab_name(tab)
        if len(title) > 24:
            title = '…' + title[-23:]
        if tab.is_active:
            _put(screen, f'▍{title} ', CYAN, bold=True)
        else:
            _put(screen, f' {title} ', MUTED)
    if is_last:
        clock = time.strftime('%H:%M:%S')
        gap = screen.columns - screen.cursor.x - len(clock)
        if gap > 0:
            _put(screen, ' ' * gap, MUTED)
            _put(screen, clock, CYAN, bold=True)
    screen.cursor.bold = False
    return screen.cursor.x
