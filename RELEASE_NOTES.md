# 0.1.0 · Proposed first release

This local preview introduces a single-file Godot 4 inspector for placement review.

- Detect obstructed doorway approaches on both faces using live physics bodies, layer masks and explicit exclusions.
- Compare rotated boxes and reserved clearances. Report penetration in metres.
- Check equipment against a named support and distinguish embedding, floating and missed supports.
- Return structured findings and coverage counts. Run the included workshop headlessly or switch layouts with Space.

Tested headlessly on Godot 4.8 stable. The [workshop](README.md#try-the-workshop) demonstrates five findings and a clean repeat. Other engine versions and windowed rendering remain unverified.

The toolkit requires explicit registration. It does not infer routes, inspect exact mesh surfaces or certify accessibility. See the [measurement limits](README.md#read-the-report) before using the results as a build check.

Unpublished. License approval is pending.
