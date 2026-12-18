# Fast Build

**Build walls, floors and stairs in two clicks.**  
A Garry's Mod tool by **Valdez.dev**.

Tired of watching players spawn props out of nowhere and spend 40 minutes moving them around with a physgun just to finish one construction? **Fast Build is here to speed things up.**

Choose two opposite corners, check the preview and place your construction. Whether you're fitting out a shop, dividing a room or adding access to another floor, Fast Build helps you spend less time building and more time roleplaying.

## Features

- **Three construction types:** walls, floors and stairs. Press **R** to switch between them.
- **Dimensions defined by your clicks:** points A and B determine the size of your construction.
- **Original Hunter Plastic panels:** the familiar small square tiles and stock panel thickness.
- **Live preview:** see the shape, dimensions and endpoints before placing it, tinted with your physgun color.
- **Optional 45° wall alignment:** snap to straight or diagonal directions, with a stability margin to prevent unwanted switching.
- **Point B in empty space:** position it along your crosshair at an adjustable distance. Solid obstacles stop it from going farther.
- **Automatic stairs:** the selected corners determine the footprint and height; the tool generates the steps.
- **Standard building tools:** move constructions with the physgun, change their material with the Material tool and copy them with the Sandbox duplicator.
- **Simple undo:** remove an entire construction, including a complete staircase, with one press of **Z**.

## Getting started

Open **Q → Tools → Construction → Fast Build**.

1. Press **R** to choose **Walls**, **Floors** or **Stairs**. The active type appears in the upper-left tool help and on the toolgun screen.
2. Left-click a surface to place **point A**.
3. Aim to position **point B**, the opposite corner. Check the preview and dimensions.
4. Left-click again to create your construction.

Walls can extend upward or downward from A. Floors stay horizontal at A's height. Floor and stair footprints follow the map's X/Y axes; stairs rise along the longer side of their footprint.

The preview turns coral when placement is invalid. The physgun color affects the preview; placed panels keep their original appearance.

## Controls

| Input | Action |
| --- | --- |
| Left click | Place A, then confirm B |
| R | Cycle Walls → Floors → Stairs |
| Right click | Cancel the current point A |
| Z | Undo the last construction |

Changing construction type or switching weapons also cancels the current point A.

## Settings

- **Auto align 45°:** align walls during placement. If the crosshair cannot intersect the selected axis, B fits onto that axis near the obstacle; its marker shows the actual position.
- **Place point B in empty space:** enable free-space placement, or disable it to select B directly on a surface.
- **Point B distance:** **0** uses the initial distance from you to A. Values **1–100** set a distance of **4–400 Source units**, limited by solid obstacles.

## Installation

Copy the `fast_build` folder into:

```text
GarrysMod/garrysmod/addons/
```

Restart the game or server, then select Fast Build from the tool menu. No additional addons are required.

For multiplayer, install it on the server. Client Lua files are sent automatically. The tool uses the Sandbox building system; RP servers must provide access to compatible toolgun tools.

Server owners can adjust the shared per-player construction limit with `sbox_maxfast_build_walls` (default: **100**). Each wall, floor or complete staircase counts as one construction.

---

**Less time building. More time roleplaying.**
