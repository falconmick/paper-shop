# Run from Windows with PowerShell 7 after creating a fresh sandbox.
param([ValidatePattern('^[a-z0-9][a-z0-9-]*$')][string]$Name = 'paper-shop')

$ErrorActionPreference = 'Stop'
$target = "$Name.sbx"
$root = '/home/agent/workspace/paper-shop'
$file = "paper-shop-$([guid]::NewGuid().ToString('N')).bundle"
$bundle = Join-Path $env:TEMP $file
Push-Location (Join-Path $PSScriptRoot '..')
try {
    # Preserve the existing Git history even before the VM has GitHub access.
    if ((git remote get-url origin) -notin @('https://github.com/falconmick/paper-shop.git', 'git@github.com:falconmick/paper-shop.git')) {
        throw 'Run this script from the falconmick/paper-shop checkout.'
    }
    $author = git config --get user.name
    $email = git config --get user.email
    if (!$author -or !$email) { throw 'Set your Git name and email before initializing the repository.' }

    git bundle create $bundle refs/heads/main
    if ($LASTEXITCODE) { throw 'Could not package the local main branch.' }
    ssh -o BatchMode=yes $target "set -e; paper-shop-key --ensure; mkdir $root"
    if ($LASTEXITCODE) { throw 'Cannot create checkout. Refusing to overwrite any existing directory.' }
    scp -q -o BatchMode=yes $bundle "${target}:/home/agent/$file"
    if ($LASTEXITCODE) { throw 'Git bundle transfer failed.' }
    ssh -o BatchMode=yes $target "set -e; cd /home/agent; trap 'rm -f $file' EXIT; git clone -b main $file $root; cd $root; git remote set-url origin git@github.com:falconmick/paper-shop.git; paper-shop-key --configure"
    if ($LASTEXITCODE) { throw 'Git initialization failed.' }

    @($author, $email) | ssh -o BatchMode=yes $target 'set -e; cd ~/workspace/paper-shop; tr -d "\r" | { IFS= read -r name; IFS= read -r email; git config user.name "$name"; git config user.email "$email"; }'
    if ($LASTEXITCODE) { throw 'Git identity setup failed.' }
    ssh -o BatchMode=yes $target 'set -e; cd ~/workspace/paper-shop; t3 environment name "Paper Shop"; t3 project add --title "Paper Shop" "$PWD"'
    if ($LASTEXITCODE) { throw 'Check Git and T3 registration inside the VM before continuing.' }
    Write-Host "Run ./sandbox/Show-DeployKey.ps1 -Name $Name to grant this VM GitHub access."
} finally {
    if (Test-Path -LiteralPath $bundle) { Remove-Item -LiteralPath $bundle }
    Pop-Location
}
