# Security

Report vulnerabilities privately through GitHub's "Report a vulnerability" on this repository.

Things to know when using Northstar:

- The NSOH agent can ask to run editor commands, Lua, shell commands or to overwrite buffers.
  `nsoh.editor_access` is `"confirm"` by default. `"allow"` trusts the model with your machine.
- Debugging a program runs it. Building for debug runs the project's build scripts.
- `.vscode/launch.json` from a cloned repository can name any program. Read it before starting a session.
- `northstar.user.lua` is ordinary Lua and runs at startup.
