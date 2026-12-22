# Halliwell Spatial QA

Find blocked door approaches, overlapping props and misplaced equipment in Godot 4 scenes. Register only the objects and clearances you want checked. A single GDScript returns measurements and object IDs in a JSON-ready dictionary.

**Local preview · 0.1.0 proposed**

**This preview supports Godot 4.8 stable at minimum.** The windowed workshop and headless suite were verified on macOS. Earlier releases are untested. No plugin activation, network access, account, model or external asset is required.

## Try the workshop

Open `project.godot` and press **F5**. Press **Space** to switch between the original and corrected layouts. You can also run both layouts from the project root with Godot on your PATH.

```sh
godot --headless --no-header --path .
godot --headless --no-header --path . -- --fixed
```

The first command prints five findings. The second repeats the checks with an empty findings array. Both layouts are successful demonstrations and exit with status zero.

| Original layout | Report |
| --- | --- |
| Crate on the entry's positive Z side | `doorway.obstructed` |
| Parcel intrudes into the aisle | `keepout.blocked` |
| Parcel overlaps the bin by 15 cm | `solid.intersection` |
| Meter sits 8 cm inside the bench | `support.embedded` |
| Radio floats 33 cm above it | `support.floating` |

The crate is a physics body. The other five objects use registered mesh bounds. The teal aisle marks a reserved volume.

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

Register solids with unique, nonblank IDs. Create a fresh inspector after objects move. For a static box-only check, omit the doorway and call `qa.inspect()` without a physics space.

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

[Contribution guide](CONTRIBUTING.md) · [Security reporting](SECURITY.md) · [Proposed release notes](RELEASE_NOTES.md)

## Release status

This preview has no distribution license. Publication and licensing are pending approval. [Godot](https://godotengine.org/license/) is installed separately and is not bundled.
