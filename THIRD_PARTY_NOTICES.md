# SmileyLog – license information

Copyright (C) 2026 JRod Games

SmileyLog is free software: you can redistribute it and/or modify it under the
terms of the GNU General Public License as published by the Free Software
Foundation, either version 3 of the License, or (at your option) any later
version. See [LICENSE](LICENSE).

The names "SmileyLog" and "JRod Games" and the SmileyLog app icon are not
covered by this license. Modified versions must use a different name and icon.

## Third-party components

| Component | License | Location |
|---|---|---|
| Godot Engine | MIT | engine / export templates |
| OmnEmoji (Godot plugin) | MIT | `addons/omnemoji/LICENSE` |
| Noto Color Emoji font | SIL Open Font License 1.1 | `addons/omnemoji/third_party/noto-emoji/` |
| Noto Sans font | SIL Open Font License 1.1 | `addons/omnemoji/third_party/noto-sans/` |
| Roboto font (main text font) | SIL Open Font License 1.1 | `assets/fonts/Roboto-OFL.txt` |
| Share (Android plugin, own code) | GPL-3.0-or-later | `addons/Share/` |

The full license texts of all components above, including the third-party parts
of the Godot Engine, are shown inside the app under
the last menu tab (**⋯**) under **About → Open-source licenses**. To update the bundled texts after
changing a license file, run `python3 _dev/gen_licenses.py`.
