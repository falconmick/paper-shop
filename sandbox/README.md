# Paper Shop development

The working VM is `paper-shop.sbx`. Its Git repository lives at
`/home/agent/workspace/paper-shop`. Windows holds a starter copy, with no live
mount or file synchronization. The VM is the development machine.

## Connect

From Windows, run `./sandbox/Connect.ps1` in PowerShell 7 to check Codex login.
If needed, complete the device sign-in from your terminal. Never paste the code
or a token into chat. SSH automatically starts a stopped VM.

In T3 Desktop, open **Settings → Environments → Add environment → SSH** and
enter `paper-shop.sbx`. Select **Paper Shop** on that machine. In project settings,
leave the workspace default on Inherit or select New worktree. Import the actions
from `t3.json` if prompted. With no Git remote, choose local `main` as the base.
Use a new worktree per chat. Existing Windows chats stay on Windows.

For Rider or WebStorm, try Remote Development over SSH with the same alias and
open the worktree path printed by `git rev-parse --show-toplevel`. Use the
OpenSSH configuration. An SFTP check alone does not verify the JetBrains client.

## Windows demo

The main checkout serves a separate demo on Windows loopback. From PowerShell:

```powershell
Invoke-RestMethod -Uri http://127.0.0.1:5080/ -Method Get
```

To recreate the demo on an initialized VM, run these commands from Windows:

```powershell
sbx run --detach --name paper-shop
ssh paper-shop.sbx 'cd ~/workspace/paper-shop && PAPER_SHOP_API_BIND=0.0.0.0:5080 bash scripts/api.sh start'
sbx port publish paper-shop 127.0.0.1:5080:5080
```

Stop just the demo with `ssh paper-shop.sbx 'cd ~/workspace/paper-shop && bash scripts/api.sh stop'`.
Release the Windows port with `sbx port unpublish paper-shop 127.0.0.1:5080:5080`.

## Run the example in a worktree

Testing was performed from T3.

Run these commands at the root of a Linux worktree.

```bash
dotnet build src/backend/PaperShop.Api
bash scripts/api.sh start
# Use the printed URL to test the API. GET / returns Hello World!
bash scripts/api.sh stop
```

Start republishes the current source into a disposable container. Run it again
after edits. Each checkout gets a separate Compose project and dynamic loopback
port. T3 can forward the displayed port from its Servers list. For example,
if the sandbox port is 32768, run this in Windows and open http://127.0.0.1:5081/.

```powershell
ssh -N -L 127.0.0.1:5081:127.0.0.1:32768 paper-shop.sbx
```

The settle action stops the current stack. Stop it manually before deleting a
worktree if that action did not run. The VM, Docker engine and Git metadata are
shared. Worktrees do not provide a security boundary between agents.

## Recreate the starter

Use a fresh sandbox name. This initializes the example from the original Windows
files. For an existing project, restore its Git backup instead. Stopping the VM
preserves its disk. Removing it deletes private checkouts, credentials, T3 state
and Docker data. Back up work outside the sandbox before removal.

The local kit targets Docker's Linux x64 Codex workload. It includes T3 0.1.17,
Node 26.15.1 LTS and .NET SDK 11.0.101. Use a Docker Buildx builder that supports
OCI export. From the Windows starter root in PowerShell 7, after signing in to Docker:

```powershell
sbx setup ssh
docker buildx inspect paper-shop-kit
if ($LASTEXITCODE) { docker buildx create --name paper-shop-kit --driver docker-container }
$env:BUILDX_BUILDER = 'paper-shop-kit'
sbx create --name paper-shop-new --skills off --static-mcp none --kit ./sandbox/paper-shop codex
./sandbox/Initialize.ps1 -Name paper-shop-new
./sandbox/Connect.ps1 -Name paper-shop-new
```

Initialization copies only the listed starter files and sets the repository's
Git identity from Windows. It refuses an existing checkout. No remote is created.
Docker's SSH agent forwarding is an independent host setting. Check
`sbx settings get ssh.agentForwardingEnabled` before granting access to agents.
