# TI-Menu

Two menus for the TI-99/4A with a [TIPI](https://github.com/jedimatt42/tipi).
Each lists the games in a folder; type a number and press Enter to start one.
The folders are read every time, so a new game shows up without rebuilding.

| Menu | Cartridge | How to start it | Games |
| --- | --- | --- | --- |
| Assembly | Editor/Assembler | Option 5, `TIPI.TIMENUASM` | `TIPI.GAMES.ASM` |
| Extended BASIC | Extended BASIC | `RUN "TIPI.TIMENUXB"` | `TIPI.GAMES.XB` and `TIPI.GAMES.BAS` |

| Assembly | Extended BASIC |
| --- | --- |
| ![The assembly menu, listing 24 games](img/timenuasm.png) | ![The Extended BASIC menu, listing 15 games](img/timenuxb.png) |

Keep Alpha Lock down while typing. A page shows 36 games; with more, Enter
alone shows the next page. Each menu shows up to 99 games.

TI BASIC programs cannot start other programs, so the Extended BASIC menu also
starts the TI BASIC games. Most work, but not all.

## Adding a game

Put it in the right folder on the TIPI, either as a single file or as a folder
holding all its files. From a folder, the menus start:

- Assembly: the program named like the folder, else the first program by name.
  Only for option 5 programs. The other parts load by themselves (`PARSEC`,
  `PARSED`, `PARSEE`...).
- Extended BASIC: `LOAD`, else the program named like the folder, else the
  first program by name.

Many Extended BASIC games look for their files on `DSK1`, so that menu turns
on the TIPI's `AUTO` setting. The TIPI then points DSK1 at the folder of each
program it loads, until the console is reset.

Leave `DSK1_DIR` empty in the TIPI's settings: Extended BASIC runs `DSK1.LOAD`
when it starts, so a game's folder there would start that game every time.

## Build and deploy

Needs Python and [xdt99](https://github.com/endlos99/xdt99) in `C:\xdt99`.

```powershell
.\scripts\build.ps1    # into build\
.\scripts\deploy.ps1   # commits and pushes to GitHub, builds, then copies both menus to the TIPI's root
```

`deploy.ps1` reads the TIPI's address and login from `.env`; copy `.env.example`
to `.env` and fill it in. It commits every
change; `-Message "..."` sets the commit message.
