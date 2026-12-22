# Contributing

This is a local preview. External submissions are on hold until a license and contribution channel are approved.

For review, start with a minimal scene made of primitives. Include the Godot version, expected rule, observed result and units. Replace private identifiers with neutral labels. Use the [private reporting guidance](SECURITY.md) for security issues.

Keep changes to the inspector independent of the demo. For a rule change, add a failing placement and a nearby valid placement in `tests/run.gd`. Document any change to tolerances or report fields. Run the [tests and both workshop layouts](README.md) and include the results with your patch.

Use only code and assets you have the right to contribute. Record the origin and license of any proposed dependency. Omit generated caches, logs, personal details and project exports.
