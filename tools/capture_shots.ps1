# Opens a console per "-- shot N" section of a SQL file (default sql/03_verify.sql), runs it in the mysql client and saves a PNG of the window.
# -Pipe feeds the section through stdin with --force, so statements after an error still run (Phase 4).
param([string]$Mysql = 'C:\Program Files\MySQL\MySQL Server 8.4\bin', [int]$Port = 3307, [int[]]$Only,
      [string]$File = '03_verify.sql', [string]$Prefix = 'shot', [switch]$Pipe)
$root = Split-Path $PSScriptRoot -Parent
$sqlDir = Join-Path $root 'sql'
$shotDir = Join-Path $sqlDir 'shots'
$outDir = Join-Path $root 'screenshots'
New-Item -ItemType Directory -Force $shotDir, $outDir | Out-Null

Add-Type -AssemblyName System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices;
public class W {
  [StructLayout(LayoutKind.Sequential)] public struct R { public int L, T, Rt, B; }
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h, int x, int y, int w, int ht, bool repaint);
  public delegate bool P(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(P p, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, System.Text.StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool EnableWindow(IntPtr h, bool enable);
  [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr h, int a, out R r, int size);
}
'@
[W]::SetProcessDPIAware() | Out-Null

# split the verify script into one file per shot
$sections = ((Get-Content (Join-Path $sqlDir $File) -Raw) -split '(?m)^-- shot ') | Select-Object -Skip 1
$n = 0
foreach ($s in $sections) {
    $n++
    $body = ($s -split "`n", 2)[1].Trim()
    Set-Content (Join-Path $shotDir "$Prefix$n.sql") $body -Encoding ascii
    $bat = Join-Path $shotDir "$Prefix$n.bat"
    $mysqlCmd = "mysql -u root -h 127.0.0.1 -P $Port -t"
    if ($Pipe) {
        $run = @("type shots\$Prefix$n.sql | $mysqlCmd -v --force rise_db")
    } elseif ($s -match 'should fail') {
        # source stops at the first error, so each failing statement gets its own call
        $run = ($body -split "`n") | Where-Object { $_.Trim() } | ForEach-Object { "$mysqlCmd rise_db -e `"$($_.Trim().TrimEnd(';'))`"" }
    } else {
        $run = @("$mysqlCmd -v rise_db -e `"source shots/$Prefix$n.sql`"")
    }
    @('@echo off', 'title Command Prompt', 'mode con: cols=150 lines=54', "set PATH=%PATH%;$Mysql", "cd /d $sqlDir", 'echo on') + $run |
        Set-Content $bat -Encoding ascii

    if ($Only -and $Only -notcontains $n) { continue }
    # 7 = minimized and not activated, so the window never takes keyboard focus
    (New-Object -ComObject WScript.Shell).Run("conhost.exe cmd.exe /k `"$bat`"", 7, $false) | Out-Null
    # the console window is reported under the cmd.exe child, not conhost
    $script:h = [IntPtr]::Zero
    for ($i = 0; $i -lt 40 -and $script:h -eq [IntPtr]::Zero; $i++) {
        Start-Sleep -Milliseconds 250
        $cmd = Get-CimInstance Win32_Process -Filter "Name='cmd.exe'" | Where-Object { $_.CommandLine -like "*\$Prefix$n.bat*" } | Select-Object -First 1
        $cmdPid = $cmd.ProcessId
        if (-not $cmdPid) { continue }
        [W]::EnumWindows({ param($w, $l) $q = 0; [W]::GetWindowThreadProcessId($w, [ref]$q) | Out-Null
            $c = New-Object System.Text.StringBuilder 64; [W]::GetClassName($w, $c, 64) | Out-Null
            if ($q -eq $cmdPid -and "$c" -eq 'ConsoleWindowClass' -and [W]::IsWindowVisible($w)) { $script:h = $w; return $false }; $true }, [IntPtr]::Zero) | Out-Null
    }
    $h = $script:h
    if ($h -eq [IntPtr]::Zero) { Write-Error "no window for shot $n"; continue }
    [W]::EnableWindow($h, $false) | Out-Null  # ignore keystrokes meant for other windows
    for ($i = 0; $i -lt 20 -and [W]::IsIconic($h); $i++) { [W]::ShowWindow($h, 4) | Out-Null; Start-Sleep -Milliseconds 200 }  # 4 = SW_SHOWNOACTIVATE
    $wr = New-Object W+R
    [W]::GetWindowRect($h, [ref]$wr) | Out-Null
    # off screen (PrintWindow still renders it), sized for 150 x 54 characters; a window started minimized keeps its default size
    [W]::MoveWindow($h, -4000, 0, 1366, 1126, $true) | Out-Null
    $fr = New-Object W+R
    for ($i = 0; $i -lt 30; $i++) {  # wait for "mode con" to resize the window and the queries to finish
        Start-Sleep -Milliseconds 500
        [W]::DwmGetWindowAttribute($h, 9, [ref]$fr, 16) | Out-Null  # visible frame, without the invisible resize border
        if ($i -ge 5 -and ($fr.Rt - $fr.L) -gt 1200 -and ($fr.B - $fr.T) -gt 1000) { break }
    }
    [W]::GetWindowRect($h, [ref]$wr) | Out-Null
    if (($fr.Rt - $fr.L) -le 1200) { Write-Error "shot $n window has the wrong size" }
    $full = New-Object System.Drawing.Bitmap ($wr.Rt - $wr.L), ($wr.B - $wr.T)
    $g = [System.Drawing.Graphics]::FromImage($full)
    $hdc = $g.GetHdc(); [W]::PrintWindow($h, $hdc, 2) | Out-Null; $g.ReleaseHdc($hdc)  # 2 = PW_RENDERFULLCONTENT
    $crop = New-Object System.Drawing.Rectangle ($fr.L - $wr.L), ($fr.T - $wr.T), ($fr.Rt - $fr.L), ($fr.B - $fr.T)
    $shot = $full.Clone($crop, $full.PixelFormat)
    $shot.Save((Join-Path $outDir "$Prefix$n.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $full.Dispose(); $shot.Dispose()
    Stop-Process -Id $cmd.ProcessId, $cmd.ParentProcessId -Force -ErrorAction SilentlyContinue
    "$Prefix$n saved"
}
