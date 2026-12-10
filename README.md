# AI skill backup

Private copy of the AI configuration from this machine. The repo is the backup. On the other laptop, copy the folders back, then recreate the links.

## Layout

| In this repo | Put it back at |
|---|---|
| `global/.agents` | `C:\Users\<you>\.agents` |
| `global/.cursor` | `C:\Users\<you>\.cursor` (merge into the Cursor folder; do not delete the local Cursor install) |
| `ANDROID_RULES.md` | `C:\Users\<you>\StudioProjects\ANDROID_RULES.md` |
| `project/atlas-retail-app-android/AGENTS.md` | the project root |
| `project/atlas-retail-app-android/.cursor` | the project `.cursor` |
| `project/atlas-retail-app-android/.agents` | the project `.agents` |
| `project/atlas-retail-app-android/docs` | the project `docs` |

On the source machine, the project `.agents` folder is a junction to that project's `.cursor`, so the backup stores the same files under both names. After copying the files, you can keep both folders, or replace `.agents` with the junction:

```powershell
New-Item -ItemType Junction -Path .agents -Target .cursor
```

`%USERPROFILE%\.cursor\skills` is a junction to `%USERPROFILE%\.agents\skills`. It is not in this repo. After copying `.agents`, rebuild every tool link:

```powershell
pwsh $env:USERPROFILE\.agents\relink.ps1
```

## Left out on purpose

- `%USERPROFILE%\.cursor\extensions` (about 4 GB of installed editor extensions)
- chats, `acp-sessions`, `ai-tracking`, `projects`, and `statsig-cache` files (session cache, not configuration)
- `atlas-retail-app-android\.codegraph` — `codegraph.db` is 269 MB, over GitHub's 100 MB file limit, and it is a local index of the app source. On the other laptop run `codegraph init` inside the project and `codegraph telemetry off`.

`mcp.json` has absolute paths (`JAVA_HOME`, Maestro, REA, FigCraft). Edit those after copying. Sign in to Figma and Atlassian again. Those MCP entries are only URLs.
