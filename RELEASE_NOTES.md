# Halliwell Spatial QA v0.1.0

**Publisher** Halliwell Collective · **Developer** The Duke of Shangri-La

## First release candidate

The inspector is a single GDScript file. It checks selected objects and returns a dictionary you can serialize to JSON.

- Detect obstructed doorway approaches on both faces using live physics bodies, layer masks and explicit exclusions.
- Compare rotated boxes and reserved clearances. Report penetration in metres.
- Check equipment against a named support and distinguish embedding, floating and missed supports.
- Return structured findings and coverage counts. Run the included workshop headlessly or switch layouts with Space.

Godot 4.8 stable is the minimum supported version for this preview. On macOS, the [workshop](README.md#try-the-workshop) showed five findings, zero after correction and five when switched back with Space. All ten headless checks passed. Other engine versions and platforms are unverified.

The toolkit requires explicit registration. It does not infer routes, inspect exact mesh surfaces or certify accessibility. See the [measurement limits](README.md#read-the-report) before using the results as a build check.

[Reproduce the five findings](README.md#try-the-workshop) · [Security reporting](SECURITY.md)

Local release candidate. No distribution license has been applied.
