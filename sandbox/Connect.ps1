param([ValidatePattern('^[a-z0-9][a-z0-9-]*$')][string]$Name = 'paper-shop')

$ErrorActionPreference = 'Stop'
# Docker starts a stopped sandbox when SSH connects. Authenticate only in the VM.
ssh -t -o BatchMode=yes "$Name.sbx" 'codex login status || codex login --device-auth'
if ($LASTEXITCODE) { throw "Codex login failed in $Name" }
Write-Host "Use T3 Desktop > Settings > Environments > Add environment > SSH with $Name.sbx"
Write-Host 'Project directory: /home/agent/workspace/paper-shop'
