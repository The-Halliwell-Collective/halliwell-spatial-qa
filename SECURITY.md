# Reporting a security issue in Halliwell Spatial QA

Halliwell Collective is reviewing v0.1.0. Please report suspected vulnerabilities privately. Use synthetic geometry and neutral object names.

## Where to report

- **During private review**, reply privately to the maintainer who supplied your copy. No public intake channel is active for this candidate.
- **On GitHub**, use **Security → Advisories → Report a vulnerability** on the official project repository if that option is available. Follow [GitHub’s private reporting instructions](https://docs.github.com/en/code-security/how-tos/report-and-fix-vulnerabilities/report-privately).
- If neither route is available, request a private contact from Halliwell Collective without disclosing technical details. Keep suspected vulnerabilities out of public issues, discussions and pull requests.

## What to include

1. Product version or commit, Godot version and operating system.
2. A short description of the impact and any conditions needed to reproduce it.
3. Minimal steps with a small scene built from primitives, the expected behaviour and what happened.
4. A redacted report excerpt if it helps explain the problem.

Never include credentials, private scenes, personal information or full logs. Check the report’s object IDs and collider names before sharing. Godot and automated build systems may retain the demo’s console output.

## Running examples safely

Review any unfamiliar project and its scripts before opening it. The inspector reads registered geometry and queries a physics space supplied by the caller. The demo prints JSON locally. Only share a reproduction you have permission to distribute.
