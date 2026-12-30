# Godot.Scratch.MIT · Blocks Studio for Godot

![Blocks Studio in the Godot editor](docs/studio.png)

Blocks Studio adds a **Blocks** workspace beside 2D, 3D and Script in the Godot editor. It is an experimental fork of [Endless OS Foundation's Godot Block Coding](https://github.com/endlessm/godot-block-coding/tree/1e34ea0), distributed under the MIT license. Tested with Godot 4.7.2 standard.

## Try it

1. Unzip the starter and import `project.godot` in Godot. Allow the initial asset scan to finish.
2. Open `orbit.tscn` and select **Scout → BlockCode** in the Scene tree. You can also select Scout and click **Blocks**.
3. Click the yellow green-flag block to preview Scout moving on the stage. Click it again to stop. Click **Run** or press F6. Press Space to turn and click Scout to say hello. Stop with F8.
4. Change the number in **move 3 steps**, save, and run again. Switch to **2D** to move Scout. Switch back to **Blocks** to see the same position. The go-to block resets the position at runtime. Remove it to start at the position you set.
5. Use the expand button by **Stage** to show or hide Godot's docks. Narrow workspaces enter distraction-free mode automatically.

## Use in another project

Extract the plugin archive at your project root. Confirm that `res://addons/block_code/plugin.cfg` exists, then enable **Blocks Studio** under Project → Project Settings → Plugins. Keep the folder name. This replaces the upstream plugin and registers the same class names. Use a copy or version control when trying it on an existing project.

## Build a scene

- The new scene button creates a 2D stage in a new .tscn file. **Sprite** creates a Sprite2D and its BlockCode child. **Add node** creates a child of the selection. **Instance** adds a packed scene. Use the Scene tree for reparenting, deleting or editing nested scenes.
- Drag sprites on the stage or edit X, Y, size, rotation and visibility. Press Enter to rename. The duplicate button copies common sprite properties, costumes and a separate block script. Use Godot's Duplicate command for complete node hierarchies.
- **Costume** adds a project texture to the sprite's wardrobe. The pencil paints a bitmap copy with a brush, eraser, undo and clear. Painted textures are embedded in the scene and limited to 512 pixels on the longest side. **Backdrop** adds a stretched sprite behind the scene. **Sound** adds an AudioStreamPlayer to the current node. Select it to preview the audio. For uncompressed 8-bit or 16-bit WAV clips, choose **Edit waveform**. Drag to select a range, preview it, then trim, delete, reverse, fade or silence it. Apply saves a one-shot copy inside the scene. The imported audio stays unchanged. Use the dialog’s Undo before applying or Godot’s Undo afterwards.
- Click a stack on a sprite to preview its motion without changing saved properties. Click again or press Stop to restore the stage. Preview supports move, turn, go to, glide, bounce, wait, say, repeat and forever with literal inputs. Speech appears above the stage. This works on Sprite2D children of an untransformed Node2D root. Run the scene for other nodes, expression inputs, messages and arbitrary scripts.
- Search the palette or choose a category. Drag a block under an event or into a slot. Drag it back to the palette to remove it. Right-click a block for Duplicate and Delete. Scroll to zoom. Drag empty canvas to pan.
- Drag a node, file or Inspector property onto the block canvas. Hold Ctrl while dropping a property for a setter. Enable Advanced and search GDScript to insert a runtime statement. The GDScript button shows the generated source.
- Use Godot coordinates. Positive Y points down, angles are clockwise and zero points right. The starter moves a fixed number of pixels per frame. For frame-independent movement use the every-frame event and delta.
- Use Godot's native scene tabs, Inspector, input map, debugger, animation tools, 3D editor and export presets at any time.

## How it works and current limits

Blocks and generated GDScript are stored together in BlockCode resources in the Godot scene. At runtime the child attaches the generated script to its parent. Handwritten scripts belong on separate nodes. Adding blocks to an ordinary scripted node is disabled in the canvas to prevent replacement. Existing BlockCode nodes and custom script types should be reviewed before running. Only open and run projects you trust.

This is a working prototype. The editor stage shows the 2D world at project resolution. Gameplay uses Godot's scene runner. Camera transforms, CanvasLayers and 3D views may differ from this stage. Sprite picking uses rectangles in reverse scene order, and touching uses transformed bounding boxes. Event timing, cloning and collision semantics differ from Scratch. The project has no .sb3 conversion, vector costume editor, audio recording, cloud variables, or automatic conversion of handwritten GDScript into blocks. Some advanced blocks can generate invalid code. Inspect generated source and the Godot debugger if a stack fails.

## Development from the source checkout

Run `bash scripts/test-studio.sh` with Godot 4.7.2 on PATH. It imports resources, runs GUT, then tests the editor in a temporary project. The integration test checks click-to-preview, stack snapping, undo and redo, sprite creation, bitmap painting, waveform edits, duplication, view switching and scene persistence. Run `bash scripts/package.sh` to build both archives in ../dist. The downloadable starter excludes the test runner and development tools.

The upstream block editor, serialization, examples and code generation are credited in addons/block_code/LICENSE and docs/UPSTREAM.md. This fork adds the main screen, stage, scene and asset tools, Scratch-style events and movement, runtime helpers and Orbit example. It is independent of MIT Scratch and the Godot Foundation.
