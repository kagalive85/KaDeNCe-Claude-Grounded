# KaDeNCe

A first-person automation game on an alien world that hums.

![The Lull at sunset](docs/img/factory.jpg)

Earth is failing. You are a *Tuner*, dropped alone on **Sarabande** to turn it into the parts of a machine that will
save home. Your only company is **Tacit**, the dry, warm intelligence in your suit. Build, optimise, listen.
Not everything adds up.

## Play it (Windows 10 or 11, nothing to compile)

1. Get the repository.

   ```bash
   git clone --depth 1 https://github.com/kagalive85/KaDeNCe-Claude-Grounded.git
   ```

   No Git? Use the green **Code** button on this page, then **Download ZIP**, and extract it.

2. Open the `release` folder and double-click **`Play KaDeNCe.bat`**.
   The first time, it joins the four parts, checks them, unpacks the game into `release\KaDeNCe` and starts it.
   After that it just starts the game. You can move the `KaDeNCe` folder anywhere you like and run `KaDeNCe.exe`.

**Updating:** run `git pull` in the folder, then `Play KaDeNCe.bat` again. Saves are kept. Small fixes come as a file named
`update.pck`; if you play from the zip, put it next to `KaDeNCe.exe`. The version is at the bottom of the title screen.

If Windows shows a blue "protected your PC" box, choose **More info**, then **Run anyway**. The game is not signed.
If Smart App Control is on, Windows may block unsigned games with no such button.

**Needs:** a Vulkan graphics card (made for an RTX 3060 Ti), current drivers, 16 GB of memory, 2 GB of free disk space.
**Saves:** `%APPDATA%\Godot\app_userdata\KaDeNCe`

### If it runs slowly
*Hold a smooth frame rate* in Settings is on at 45 and lowers the 3D resolution when the card falls behind.
The two settings that give the most back are **Global light** and **Quality**. The game starts on High; try Extreme if
you have room to spare. The first minutes can stutter while the graphics driver prepares its shaders.

## Controls

| Key | Does | Key | Does |
|---|---|---|---|
| W A S D | Walk | Q | Build menu |
| Space | Jump | F | Dismantle |
| Shift | Run | R | Rotate |
| Ctrl | Crouch, slide | X | Copy what you look at |
| E | Use, gather (tap on the beat for double) | Alt | Hold for fine placement |
| Tab | Pockets and crafting | T | Change tool in hand |
| C | Sound the ground for ore | G | Suit lamp |
| M | Map | H | Use a poultice |
| J | Milestones | P | Photo mode |
| L | Codex | F5 | Quick save |
| Backspace | Skip a voice line | V | Overhead view, once earned |

All of them can be changed in Settings. Some creatures guard the good places; choose **They leave me be** when you start a game to turn that off.

## What is in it

- An 8.2 x 8.2 km world of nine regions, with 201 resource nodes, 36 sites and 62 creature nests placed by hand
- 136 items, 151 recipes, 90 buildings, 42 milestones in five phases, 27 studies
- Belts, splitters, lifts, storage, pipes and fluids, power, trains, drones, slip tubes and a hover sled
- **Cadence:** machines keep time. Neighbours whose tempos make a simple ratio work better together
- A voiced companion with 250 lines, in-engine cutscenes, a score that follows your factory

| | |
|---|---|
| ![Night](docs/img/night.jpg) | ![The Velvet Deep](docs/img/velvet.jpg) |
| ![Lantern Fen](docs/img/fen.jpg) | ![A station](docs/img/train.jpg) |

## For the curious

Godot 4.7 with a Rust core (`rust/`), models built by Blender scripts (`tools/blender`), sound made in
`tools/audio`, game data in `tools/data`. The plan is in [docs/PLAN.md](docs/PLAN.md).
**`docs/SPOILERS_story.md` and `tools/data/story.py` give away the whole story.**
Sources and licences are in [CREDITS.md](CREDITS.md).
