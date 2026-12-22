# Run from Windows with PowerShell 7 after creating a fresh sandbox.
param([ValidatePattern('^[a-z0-9][a-z0-9-]*$')][string]$Name = 'paper-shop')

$ErrorActionPreference = 'Stop'
$target = "$Name.sbx"
$root = '/home/agent/workspace/paper-shop'
$api = 'src/backend/PaperShop.Api'
Push-Location (Join-Path $PSScriptRoot '..')
try {
    # Explicit list for the unversioned starter. Never upload host credentials or build output.
    $files = @(
        '.gitignore', '.gitattributes', 't3.json', 'compose.yaml', 'scripts/api.sh', 'PROMPT.md',
        'sandbox/Connect.ps1', 'sandbox/Initialize.ps1', 'sandbox/README.md',
        'sandbox/paper-shop/paper-shop.yaml', 'sandbox/paper-shop/paper-shop.dockerfile',
        "$api/PaperShop.Api.csproj", "$api/Program.cs", "$api/appsettings.json",
        "$api/appsettings.Development.json", "$api/Properties/launchSettings.json"
    )
    foreach ($file in $files) {
        if (!(Test-Path -LiteralPath $file -PathType Leaf)) { throw "Missing $file" }
    }
    $author = git config --get user.name
    $email = git config --get user.email
    if (!$author -or !$email) { throw 'Set your Git name and email before initializing the repository.' }

    ssh -o BatchMode=yes $target "set -e; mkdir $root; cd $root; git init -b main; mkdir -p scripts sandbox/paper-shop $api/Properties"
    if ($LASTEXITCODE) { throw 'Cannot create checkout. Refusing to overwrite any existing directory.' }
    $files | ForEach-Object { "put $_ $root/$_" } | sftp -q -b - $target
    if ($LASTEXITCODE) { throw 'SFTP upload failed.' }

    @($author, $email) | ssh -o BatchMode=yes $target 'set -e; cd ~/workspace/paper-shop; tr -d "\r" | { IFS= read -r name; IFS= read -r email; git config user.name "$name"; git config user.email "$email"; }'
    if ($LASTEXITCODE) { throw 'Git identity setup failed.' }
    ssh -o BatchMode=yes $target 'set -e; cd ~/workspace/paper-shop; git add .; git commit -m "Initialize Paper Shop API and sandbox workflow"; t3 environment name "Paper Shop"; t3 project add --title "Paper Shop" "$PWD"'
    if ($LASTEXITCODE) { throw 'Check Git and T3 registration inside the VM before continuing.' }
} finally {
    Pop-Location
}
