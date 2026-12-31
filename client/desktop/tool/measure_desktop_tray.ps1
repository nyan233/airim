# Run only against the dedicated desktop_tray_benchmark.dart Release build
# and a synthetic database from message_storage_benchmark.dart.
param(
  [Parameter(Mandatory=$true)][string]$Fixture,
  [string]$BundlePath = "$PSScriptRoot/../build/windows/x64/runner/Release",
  [ValidateRange(0,1000)][int]$Warm = 100,
  [ValidateRange(1,100)][int]$Cold = 5,
  [ValidateRange(1,43200)][int]$IdleSeconds = 1800
)
$ErrorActionPreference='Stop'
$bundle=(Resolve-Path -LiteralPath $BundlePath).Path
$fixtureFile=Get-Item -LiteralPath $Fixture
if($fixtureFile.Name -ne 'synthetic.pb.sqlite' -or (Test-Path -LiteralPath "$Fixture-wal")){throw 'Use a closed, synthetic benchmark fixture'}
$root=[IO.Path]::GetTempPath()
$name="airim-tray-$([guid]::NewGuid().ToString('N'))"
$dir=Join-Path $root $name
New-Item -ItemType Directory -Path $dir | Out-Null
Copy-Item -LiteralPath $fixtureFile.FullName -Destination "$dir/synthetic.pb.sqlite"
New-Item -ItemType File -Path "$dir/synthetic.marker" | Out-Null
Write-Output "Output directory $dir"

if (-not ('TrayTest' -as [type])) {
Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class TrayTest {
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern IntPtr FindWindowEx(IntPtr parent, IntPtr child, string cls,string caption);
 [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr handle,out uint pid);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr handle);
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr handle,uint msg,IntPtr w,IntPtr l);
 public static IntPtr Window(int pid,string name) {
   IntPtr h=IntPtr.Zero;
   while((h=FindWindowEx(IntPtr.Zero,h,name,null))!=IntPtr.Zero){uint owner;GetWindowThreadProcessId(h,out owner); if(owner==pid)return h;}
   return IntPtr.Zero;
 }
 public static long Click(IntPtr h) {
   long ticks=(DateTime.UtcNow.Ticks-621355968000000000L)/10;
   if(!PostMessage(h,0x8008,(IntPtr)1,(IntPtr)0x202))throw new Exception("tray callback failed");
   return ticks;
 }
 public static bool Close(IntPtr h){return h!=IntPtr.Zero&&PostMessage(h,16,IntPtr.Zero,IntPtr.Zero);}
}
'@
}
function Wait-Phase([string]$sample,[int]$previous){
$timer=[Diagnostics.Stopwatch]::StartNew()
do {
 if(Test-Path $sample){
  $lines=Get-Content $sample -ErrorAction SilentlyContinue
  $n=@($lines|Where-Object{$_ -like "switched *"}).Count
  if($n -gt $previous){return $lines}
 }
 Start-Sleep -Milliseconds 25
}while($timer.Elapsed.TotalSeconds -lt 13)
throw "timing sample timeout $previous"
}
function Invoke-AirTrial([string]$name,[int]$warm=10,[int]$cold=2,[int]$seconds=12){
$dir=Join-Path $root $name
$idnum=[int](Get-Content "$dir/testing.pid")
$sample="$dir/tray.samples"
$core=Get-Process -Id $idnum
if($core.Path -ne "$bundle\airim-host.exe".Replace('/','\')){throw 'wrong host'}
$tray=[TrayTest]::Window($idnum,'AirIM.Core.Tray')
if($tray -eq [IntPtr]::Zero){throw 'no tray'}
$all=Wait-Phase $sample 0
for($i=0;$i -lt $warm+$cold;$i++){
    $last=($all | Where-Object {$_ -like 'switched *'} | Select-Object -Last 1).Split(' ')
    $ui=Get-Process -Id ([int]$last[1])
    $hwnd=[TrayTest]::Window($ui.Id,'FLUTTER_RUNNER_WIN32_WINDOW')
    if($hwnd -eq [IntPtr]::Zero){throw 'no UI'}
    $core.Refresh();$ui.Refresh()
    $peak=$core.WorkingSet64+$ui.WorkingSet64
    $n=@($all|Where-Object{$_ -like 'switched *'}).Count
    $watch=[Diagnostics.Stopwatch]::StartNew()
    if(![TrayTest]::Close($hwnd)){throw 'close UI failed'}
    while([TrayTest]::IsWindowVisible($hwnd) -and $watch.ElapsedMilliseconds -lt 2000){Start-Sleep -Milliseconds 10}
    if([TrayTest]::IsWindowVisible($hwnd)){throw 'UI did not hide'}
    Start-Sleep -Milliseconds 220
    $kind="warm"
    $delay=0
    if($i -ge $warm){
        $kind="cold"
        if(!$ui.WaitForExit(23000)){throw 'renderer still alive'}
        $delay=$watch.ElapsedMilliseconds
        if($i -eq $warm -and $seconds -gt 0){
           if(Get-CimInstance Win32_Process -Filter "ParentProcessId=$idnum"){throw 'Unexpected child before deep idle'}
           Start-Sleep -Seconds 30
           for($j=0;$j -lt $seconds;$j++){
             $core.Refresh()
             "$j $($core.WorkingSet64) $($core.PrivateMemorySize64) $($core.HandleCount) $($core.Threads.Count)" | Add-Content -Path "$dir/memory.txt"
             Start-Sleep -Milliseconds 1000
           }
        }
    }
    $core.Refresh()
    $background=$core.WorkingSet64
    if(!$ui.HasExited){$ui.Refresh();$background+=$ui.WorkingSet64}
    $start=[TrayTest]::Click($tray)
    $all=Wait-Phase $sample $n
    $ready=($all | Where-Object {$_ -like "ready *"} | Select-Object -Last 1).Split(' ')
    $inputTs=($all | Where-Object {$_ -like "input *"} | Select-Object -Last 1).Split(' ')
    $switched=($all | Where-Object {$_ -like "switched *"} | Select-Object -Last 1).Split(' ')
    $elapsed=([long]$ready[2]-$start)/1000.0
    if($elapsed -le 0 -or ($kind -eq "cold") -eq ($last[1] -eq $ready[1])){throw 'window timing invalid'}
    $interaction=([long]$switched[2]-[long]$inputTs[2])/1000.0
    "$kind $i $peak $background $elapsed $interaction $delay" | Add-Content -Path "$dir/result.txt"
}
if(![TrayTest]::Close($tray)){throw 'quit failed'}
if(!$core.WaitForExit(12000)){throw 'host exit timeout'}
Get-Content "$dir/result.txt" | Select-Object -Last 5
}

$previousEnv=@{}
foreach($item in 'AIRIM_STATE','AIRIM_SUPPORT_DIR','AIRIM_TRAY_MODE','AIRIM_CHILD'){
  $previousEnv[$item]=[Environment]::GetEnvironmentVariable($item)
}
try {
  $env:AIRIM_SUPPORT_DIR=$dir
  $env:AIRIM_STATE="$dir/synthetic.pb"
  $env:AIRIM_TRAY_MODE='memory'
  $env:AIRIM_CHILD=$null
  $process=Start-Process -FilePath "$bundle/airim-host.exe" -WorkingDirectory "$bundle" -WindowStyle Hidden -PassThru
  Set-Content -LiteralPath "$dir/testing.pid" -Value $process.Id
  Wait-Phase "$dir/tray.samples" 0 | Out-Null
  Invoke-AirTrial $name $Warm $Cold $IdleSeconds
} finally {
  foreach($item in $previousEnv.Keys){[Environment]::SetEnvironmentVariable($item,$previousEnv[$item])}
  if($null -ne $process -and !$process.HasExited){
    [TrayTest]::Close([TrayTest]::Window($process.Id,'AirIM.Core.Tray')) | Out-Null
  }
}
