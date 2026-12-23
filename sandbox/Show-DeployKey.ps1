param([ValidatePattern('^[a-z0-9][a-z0-9-]*$')][string]$Name = 'paper-shop')

ssh -o BatchMode=yes "$Name.sbx" paper-shop-key
if ($LASTEXITCODE) { throw "Could not retrieve the Paper Shop public key from $Name." }
