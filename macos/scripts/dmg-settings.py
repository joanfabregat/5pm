# The installer window, for dmgbuild. Resources/dmg/background.svg is drawn for these positions.
app = defines["app"]  # noqa: F821
resources = defines["resources"]  # noqa: F821

format = "UDZO"
filesystem = "HFS+"
files = [(app, "5pm.app")]
symlinks = {"Applications": "/Applications"}
icon = f"{resources}/AppIcon.icns"
background = f"{resources}/dmg/background.png"  # With the @2x one next to it.

# The height includes the title bar. The background is a little taller than what is left.
window_rect = ((240, 200), (720, 492))
default_view = "icon-view"
icon_size = 160
text_size = 15
icon_locations = {"5pm.app": (190, 215), "Applications": (530, 215)}
