# Security reporting

For this local preview, contact the maintainer privately through the channel that supplied your copy. Public intake is pending. If you lack a private channel, request one without sharing vulnerability details.

Include the affected revision, Godot version, impact and minimum reproduction with synthetic inputs. Keep exploit details and sensitive data out of public issues. Never send credentials, private scenes or unredacted logs.

The inspector reads registered geometry and queries a caller-supplied physics space. It returns data to the caller. The demo prints reports to standard output, which Godot or a build runner may log. IDs and collider names can reveal project details. Redact them before sharing. Review scripts before opening or running unfamiliar Godot projects.
