# Draw a Roblox icon

Unzip this folder. In a coding assistant, open the folder and ask it to read SKILL.md. For a quick test, give it this prompt.

> Use roblox-stud-icons. Draw a little service robot with a gold antenna, matching headphones, a white shell and a dark glass face. Use references/robot.py for the design. Give me a smooth SVG and a studded SVG. Keep the screen clean. Check both at 32 and 64 pixels, then export transparent PNGs. Show me the proof side by side.

For a new subject, replace the robot description and have the assistant write a new drawing in your project. Only run Python collections you trust.

## Run it locally

Open a terminal inside this folder. With Python 3.9 or newer, the following creates SVGs and an offline HTML gallery.

```sh
python3 scripts/draw.py --collection references/robot.py --styles stud,smooth --out my-robot
```

Open my-robot/gallery.html. You can compare the finishes, adjust the stud strength and save a transparent PNG there. Keep the SVG for later edits.

For the same robot with pink trim, change one option.

```sh
python3 scripts/draw.py --collection references/robot.py --styles stud,smooth --swap gold=rose --out pink
```

Use `gold=mint` for the green version. Full batch PNG exports require Pillow 10+ and rsvg-convert. The two commands below render a preview and compare it with the full export. Inspect the proof between commands. Use a new output folder on each run.

```sh
python3 scripts/draw.py --collection references/robot.py --preview --styles stud,smooth --out review
python3 scripts/draw.py --collection references/robot.py --full --check-preview review --out final
```

Run `python3 scripts/draw.py --list` to see the 48 built-in examples. The robot is an additional drawing in the references folder. All rendering happens locally.
