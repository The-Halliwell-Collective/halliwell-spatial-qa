# Halliwell Spatial QA

**v0.1.0** · **Publisher** Halliwell Collective · **Developer** The Duke of Shangri-La

Check a Godot 4 scene for blocked doorways, overlapping props and misplaced equipment. Register the objects and clearances that matter to you. The inspector returns object IDs, measurements in metres and coverage counts in a JSON-ready dictionary.

| Original · 5 findings | Corrected · 0 findings |
| --- | --- |
| [![A crate blocks the entry, a parcel overlaps the bin and aisle, and two devices sit at the wrong heights.](docs/images/defective.png)](docs/images/defective.png) | [![The entry and aisle are clear, the boxes are separate and both devices rest on the bench.](docs/images/corrected.png)](docs/images/corrected.png) |

Both views use the same camera. Select an image for a full-size view.

## Try the workshop

The minimum supported version is **Godot 4.8 stable**. The workshop was verified on macOS with this version. No plugin activation, external assets, network connection or account is needed.

1. Extract the entire project if you received an archive. In Godot’s Project Manager, select **Import** and choose the root `project.godot`.
2. Open the project and click **Run Project** (the play triangle). The workshop is built at runtime, so the editor can show an empty grid before you start it.
3. Click inside the running workshop and press **Space**. The count should change from **5** to **0**. Press **Space** again to restore the original five findings. The Output panel shows a JSON report for each check.

| Original finding | How the corrected layout clears it |
| --- | --- |
| `doorway.obstructed` | Move the crate clear of the entry’s +Z approach. |
| `keepout.blocked` | Move the parcel out of the teal aisle, where it intrudes 45 cm. |
| `solid.intersection` | The same move clears a 15 cm overlap with the bin. |
| `support.embedded` | Raise the meter 8 cm to the bench surface. |
| `support.floating` | Lower the radio 33 cm to the bench surface. |

The crate is a physics body. The five registered solids are the bench, meter, radio, bin and parcel. The teal strip marks one reserved volume.

### Reproduce from a terminal

Run these commands in the directory containing `project.godot`. The first command checks that the Godot executable is on your PATH.

```sh
godot --version
godot --headless --no-header --path .
godot --headless --no-header --path . -- --fixed
```

The two runs print one JSON object each. Keep the standalone `--` before `--fixed` so Godot passes the option to the demo. Both runs exit with status zero, even when the demo detects defects. Compare the `findings` arrays and check that both runs cover the same objects. The corrected report should contain the following values.

```json
{"checked":{"contacts":2,"door_faces":2,"keepouts":1,"solids":5},"findings":[]}
```

## Inspect your scene

Copy [addons/spatial_qa](addons/spatial_qa) into your project's `addons/` directory. Attach the example below to a Node3D with two MeshInstance3D children named `Bench` and `Radio`, and a Marker3D named `Entry`. Place the marker at the floor centre of the opening, with local X across the width and local Y up. Use metres.

```gdscript
extends Node3D

const Inspector := preload("res://addons/spatial_qa/inspector.gd")

func _physics_process(_delta: float) -> void:
    set_physics_process(false)
    var qa := Inspector.new()
    qa.add_mesh("bench", $Bench)
    qa.add_mesh("radio", $Radio, "bench")
    qa.add_doorway("entry", $Entry.global_transform, 1.4)
    var report := qa.inspect(get_world_3d().direct_space_state)
    print(JSON.stringify(report))
```

Register solids with unique, nonblank IDs. Create a fresh inspector after objects move. To reproduce a floating device with the example above, give both meshes a 1 m BoxMesh, place the bench at the origin and set the radio’s position to `(0, 1.2, 0)`. Expect `support.floating` with `gap_m` of 0.20. For a static box-only check, omit the doorway and call `qa.inspect()` without a physics space.

| Method | Input and behaviour |
| --- | --- |
| `add_mesh(id, node, support = "")` | Takes a snapshot of the mesh's local bounding box in world space. Handles off-centre origins. |
| `add_box(id, center, size, support = "")` | Takes a world Transform3D at the box centre and a Vector3 of positive full local dimensions. Scale is applied once. |
| `add_keepout(id, center, size)` | Same box convention. Reserve an aisle, chair pull-back area or other clear space. Zones may overlap each other. |
| `add_doorway(id, threshold, width, exclude = [])` | Uses an upright, unscaled world Transform3D and clear width over 0.10 m. Pass an array of body RIDs such as `[door_leaf.get_rid()]` to ignore specific bodies. |
| `inspect(space = null, collision_mask = 1)` | Queries physics bodies on layer 1 by default. Supply a nonzero layer mask for other layers. Call during physics processing after bodies have synchronized. |

## Read the report

`checked` counts valid solids, keepouts, support comparisons and door faces. Verify those counts against your intended scope. An empty registration checks nothing. Treat any `invalid.input` finding as incomplete coverage. A finding identifies its `subject` and a rule, plus evidence specific to that rule.

```json
{"rule":"support.embedded","subject":"Meter","other":"Bench","gap_m":-0.08}
```

- **Intersections** use oriented boxes and the separating-axis test. Penetration over 0.025 m produces `depth_m`. For finer detail, use smaller proxy boxes. Bounding boxes can overstate contact on hollow or irregular meshes.
- **Supports** need an explicit solid ID, for example a tabletop or floor. The pair uses a ±0.02 m contact tolerance in place of the ordinary overlap test. Negative `gap_m` means embedded. Positive means floating. `support.missed` means the footprints do not overlap. Only upright boxes are supported here. Any footprint overlap counts, so overhang and stability need manual review.
- **Doorways** probe both local Z faces from 0.10 to 1.10 m away and 0.10 to 1.90 m above the threshold, inset 0.05 m from each jamb. Each blocked face reports distinct names from up to eight shape hits. Names can repeat across bodies. Mesh-only objects need colliders for this check. The central 0.20 m, door motion and Area3D triggers are outside the probe.
- **Scope** is explicit. The inspector does no automatic scene traversal, pathfinding, accessibility certification, image capture or repairs. Box checks reject shear and use pairwise comparisons. Run on a bounded group when needed. For adjoining areas, include objects on both sides.

## Verify changes

```sh
godot --headless --path . --script tests/run.gd
```

Expect `Spatial QA: 10/10 passed` and exit code zero. A failed check returns one. The suite also exercises the workshop's layout switch.

[Contribution guide](CONTRIBUTING.md) · [Security reporting](SECURITY.md) · [Release notes](RELEASE_NOTES.md)

## Release status

This is a local release candidate. No distribution license has been applied. [Godot](https://godotengine.org/license/) is installed separately and is not bundled.
