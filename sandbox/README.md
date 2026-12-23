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
from `t3.json` if prompted. Choose `origin/main` once GitHub access is set up.
Use a new worktree per chat. Existing Windows chats stay on Windows.

For Rider or WebStorm, try Remote Development over SSH with the same alias and
open the worktree path printed by `git rev-parse --show-toplevel`. Use the
OpenSSH configuration. An SFTP check alone does not verify the JetBrains client.

## Grant the VM access to Paper Shop

The kit creates a separate Ed25519 key for each VM at startup. Restarting the
same VM reuses the key. All its worktrees share it. The key is outside the
checkout and is never built into the image. Only register the **public** key.

1. Run `./sandbox/Show-DeployKey.ps1` in Windows or ask the agent in the VM
   to run `paper-shop-key`. Both print the public key and the repository link.
2. Open [Deploy keys](https://github.com/falconmick/paper-shop/settings/keys),
   select **Add deploy key**, name it after the VM and paste the full
   `ssh-ed25519` line. Leave write access off for fetch-only work.
3. For feature-branch pushes, first enforce an active [branch ruleset](https://github.com/falconmick/paper-shop/settings/rules)
   for `main` restricting updates, deletion and force pushes. Allow only the
   intended maintainers to bypass it. A writable deploy key alone cannot restrict
   which branches it can update. Only enable **Allow write access** once protected.
4. From Windows, verify with
   `ssh paper-shop.sbx 'cd ~/workspace/paper-shop && git fetch origin main'`.
   Retry the failed T3 worktree after the fetch succeeds. Until then, use
   local `main` with **Start from origin** off for work that can use the local copy.

After pushing a feature branch, the agent can return a GitHub compare link
for you to open the pull request. SSH authentication alone cannot create PRs.
Remove the VM's deploy key in GitHub when retiring it. Recreating a VM requires
registering its new key. Keep Windows SSH-agent forwarding disabled to prevent
sandbox processes from using your personal identities.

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

### Test with T3

Open the worktree in T3 Desktop using the Paper Shop SSH environment. Run the
following commands in the T3 terminal from the worktree root:

```bash
dotnet build src/backend/PaperShop.Api
bash scripts/api.sh start
```

Use the URL printed by `start` to send a request to the API. The root endpoint
(`GET /`) returns `Hello World!`. If you are testing from Windows, find the
forwarded port in T3's **Servers** list and open its forwarded URL. After code
changes, run `start` again to republish the source before testing. When finished,
stop the stack:

```bash
bash scripts/api.sh stop
```

### Run the example directly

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

## Create another VM

Use a fresh sandbox name. Initialization imports the committed Windows `main`
branch and its Git history, excluding uncommitted changes. Stopping the VM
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
./sandbox/Show-DeployKey.ps1 -Name paper-shop-new
./sandbox/Connect.ps1 -Name paper-shop-new
```

Initialization refuses to overwrite an existing checkout. It uses your Windows
Git author name and email and sets the VM's SSH origin to `falconmick/paper-shop`.
The VM pins [GitHub's published Ed25519 host key](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/githubs-ssh-key-fingerprints).
Docker's `ssh.agentForwardingEnabled` setting applies to all local sandboxes.
