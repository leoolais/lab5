param(
    [Parameter(Mandatory)]
    [ValidatePattern('^[0-9]+$')]
    [string]$BuildNumber,

    [Parameter(Mandatory)]
    [ValidatePattern('^[a-f0-9]{40}$')]
    [string]$Commit
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$cluster = 'j5'
$namespace = 'j5'
$context = "k3d-$cluster"
$image = "j5/app:build-$BuildNumber-$($Commit.Substring(0, 12))"
$url = 'http://127.0.0.1:30081/'

function Invoke-LabCommand {
    param([string]$Program, [string[]]$CommandArguments)
    & $Program @CommandArguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Program failed with exit code $LASTEXITCODE"
    }
}

Invoke-LabCommand kubectl @('--context', $context, 'get', 'nodes')
Invoke-LabCommand docker @('build', '--build-arg', "GIT_COMMIT=$Commit", '-t', $image, $repoRoot)
Invoke-LabCommand k3d @('image', 'import', $image, '-c', $cluster)
Invoke-LabCommand kubectl @('--context', $context, 'apply', '-f', (Join-Path $repoRoot 'k8s/namespace.yaml'))

$manifest = (Get-Content -LiteralPath (Join-Path $repoRoot 'k8s/app.yaml') -Raw).Replace('__J5_IMAGE__', $image)
$manifest | kubectl --context $context -n $namespace apply -f -
if ($LASTEXITCODE -ne 0) { throw 'kubectl apply failed' }

Invoke-LabCommand kubectl @('--context', $context, '-n', $namespace, 'rollout', 'status', 'deployment/j5-app', '--timeout=180s')
$deployedImage = Invoke-LabCommand kubectl @('--context', $context, '-n', $namespace, 'get', 'deployment/j5-app', '-o', 'jsonpath={.spec.template.spec.containers[0].image}')
if ($deployedImage -ne $image) { throw "Expected $image, found $deployedImage" }

for ($attempt = 1; $attempt -le 15; $attempt++) {
    $response = curl.exe --noproxy 127.0.0.1 --silent --max-time 3 --include $url
    if ($LASTEXITCODE -eq 0 -and $response -match '^HTTP/\S+ 200(?:\s|$)' -and
        $response -match "^X-J5-Commit:\s*$Commit\s*$") {
        $response | Write-Output
        Write-Output "Commit $Commit deployed as $image"
        exit 0
    }
    Start-Sleep -Seconds 2
}

$response | Write-Output
throw "HTTP verification failed for $url and commit $Commit"
