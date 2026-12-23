# The design system's files

Copies of the files Kestrel builds from, out of the Kestrel design system, a Claude artifact
(<https://claude.ai/artifact/LZ4dkwwPmpJgWd5eFENJxu>). The design system is the source; a file here
changes only by copying a new version in, as a commit of its own.

| File | From | Version |
| --- | --- | --- |
| `tokens.json` | `project/tokens.json` | The same bytes in the design system's version 1797926863-37a8 and in V1 at revision `60d688b3` |
| `icons/<name>.svg` | The Icons asset group: each of the `Icon` component's glyphs, 182 of them | V1's copies at revision `60d688b3`, unchanged |
| `logo/kestrel-icon.svg` | The Logos asset group's kestrel-icon.svg: the tile, the ground and the bird | V1's copy at revision `60d688b3`, unchanged |

The build runs tools/design.py. It follows theme aliases, selects the text styles and metrics in use and uses tools/icons.py to flatten SVGs. It writes src/ui/design_generated.odin, which Git ignores. The Windows resource icon in assets/kestrel.ico is the original V1 tile, independent of the drawn title bar.
