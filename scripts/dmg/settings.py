# dmgbuild settings for the My Little CRM DMG; make-dmg.sh passes app and
# background with -D. Positions must match background.py.
import os.path

app = defines["app"]  # noqa: F821 (dmgbuild provides defines)
name = os.path.basename(app)

files = [app]
symlinks = {"Applications": "/Applications"}

format = "UDZO"
# The mounted disk's icon (sidebar, desktop, title bar): the app's own.
icon = os.path.join(app, "Contents/Resources/AppIcon.icns")
background = defines["background"]  # noqa: F821
window_rect = ((200, 120), (660, 420))
default_view = "icon-view"
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
icon_size = 128
text_size = 13
icon_locations = {name: (170, 170), "Applications": (490, 170)}
