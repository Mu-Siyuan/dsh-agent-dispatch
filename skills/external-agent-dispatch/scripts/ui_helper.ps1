# UI automation helper for external-agent-dispatch
# Requires PowerShell 7 and an interactive desktop session at Medium integrity or higher.
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class UIWin {
  public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc cb, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr hWnd);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr hWnd, StringBuilder sb, int max);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowTextLength(IntPtr hWnd);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr hWnd, StringBuilder sb, int max);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint procId);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr hWnd);
  [DllImport("user32.dll")] public static extern void SwitchToThisWindow(IntPtr hWnd, bool fAltTab);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint idAttach, uint idAttachTo, bool fAttach);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  public static uint GetWindowThread(IntPtr hWnd) { uint p; return GetWindowThreadProcessId(hWnd, out p); }
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint dwFlags, uint dx, uint dy, uint dwData, UIntPtr dwExtraInfo);
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT pt);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr hWnd, IntPtr hdcBlt, uint nFlags);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
  public const uint MOUSEEVENTF_LEFTDOWN = 0x0002;
  public const uint MOUSEEVENTF_LEFTUP = 0x0004;
  public const uint MOUSEEVENTF_WHEEL = 0x0800;
}
"@

function Test-UiAutomation {
  $id = [System.Security.Principal.WindowsIdentity]::GetCurrent()
  $groups = $id.Groups | ForEach-Object { $_.Value }
  $integrity = (whoami /groups 2>$null | Select-String -Pattern 'Mandatory Label' | Select-Object -First 1).Line
  [pscustomobject]@{
    User = $id.Name
    Integrity = if ($integrity) { $integrity.Trim() } else { 'unknown' }
    UserInteractive = [Environment]::UserInteractive
  }
}

function Get-UIWindows {
  $list = New-Object System.Collections.Generic.List[object]
  $cb = [UIWin+EnumWindowsProc]{ param($h,$l)
    if ([UIWin]::IsWindowVisible($h)) {
      $len = [UIWin]::GetWindowTextLength($h)
      if ($len -gt 0) {
        $sb = New-Object System.Text.StringBuilder ($len+2)
        [void][UIWin]::GetWindowText($h,$sb,$sb.Capacity)
        $cls = New-Object System.Text.StringBuilder 256
        [void][UIWin]::GetClassName($h,$cls,256)
        $r = New-Object UIWin+RECT
        [void][UIWin]::GetWindowRect($h,[ref]$r)
        $procId = [uint32]0
        [void][UIWin]::GetWindowThreadProcessId($h,[ref]$procId)
        $p = Get-Process -Id $procId -ErrorAction SilentlyContinue
        $list.Add([pscustomobject]@{
          Hwnd = [int64]$h
          ProcessId = [int]$procId
          Process = if ($p) { $p.ProcessName } else { '?' }
          Title = $sb.ToString()
          Class = $cls.ToString()
          X = $r.Left; Y = $r.Top
          W = ($r.Right-$r.Left); H = ($r.Bottom-$r.Top)
          Minimized = [UIWin]::IsIconic($h)
        })
      }
    }
    return $true
  }
  [void][UIWin]::EnumWindows($cb,[IntPtr]::Zero)
  return $list
}

function Get-AppWindow {
  param(
    [Parameter(Mandatory)][string]$Process,
    [string]$Title
  )
  $windows = Get-UIWindows | Where-Object {
    $_.Process -like $Process -and $_.Class -like 'Chrome_WidgetWin*'
  }
  if ($Title) { $windows = $windows | Where-Object { $_.Title -match $Title } }
  if (-not $windows) {
    $windows = Get-UIWindows | Where-Object { $_.Process -like $Process }
  }
  $windows | Sort-Object Minimized, W -Descending
}

function Show-AppWindow {
  param([Parameter(Mandatory)]$Window)
  $hwnd = if ($Window -is [int] -or $Window -is [int64]) { [IntPtr]$Window } else { [IntPtr]$Window.Hwnd }
  $fg = [UIWin]::GetForegroundWindow()
  $fgThread = [UIWin]::GetWindowThread($fg)
  $current = [UIWin]::GetCurrentThreadId()
  try {
    if ($fgThread -ne 0 -and $fgThread -ne $current) {
      [void][UIWin]::AttachThreadInput($current, $fgThread, $true)
    }
    [void][UIWin]::ShowWindow($hwnd, 9)
    [void][UIWin]::BringWindowToTop($hwnd)
    [void][UIWin]::SwitchToThisWindow($hwnd, $true)
    [void][UIWin]::SetForegroundWindow($hwnd)
  } finally {
    if ($fgThread -ne 0 -and $fgThread -ne $current) {
      [void][UIWin]::AttachThreadInput($current, $fgThread, $false)
    }
  }
  Start-Sleep -Milliseconds 450
}

function Focus-App {
  param(
    [Parameter(Mandatory)][string]$Process,
    [string]$Title
  )
  $w = Get-AppWindow -Process $Process -Title $Title | Select-Object -First 1
  if (-not $w) { throw "App window not found: $Process" }
  Show-AppWindow $w
  return $w
}

function Get-AppRect {
  param([Parameter(Mandatory)]$Window)
  $hwnd = if ($Window -is [int] -or $Window -is [int64]) { [IntPtr]$Window } else { [IntPtr]$Window.Hwnd }
  $r = New-Object UIWin+RECT
  [void][UIWin]::GetWindowRect($hwnd,[ref]$r)
  [pscustomobject]@{ Left=$r.Left; Top=$r.Top; Width=($r.Right-$r.Left); Height=($r.Bottom-$r.Top) }
}

function Save-Screen {
  param([Parameter(Mandatory)][string]$Path)
  $b = [System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Left, $b.Top, 0, 0, $bmp.Size)
  $bmp.Save($Path, [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $bmp.Dispose()
  return $Path
}

function Save-AppWindow {
  param(
    [Parameter(Mandatory)]$Window,
    [Parameter(Mandatory)][string]$Path
  )
  $hwnd = if ($Window -is [int] -or $Window -is [int64]) { [IntPtr]$Window } else { [IntPtr]$Window.Hwnd }
  $r = Get-AppRect $Window
  if ($r.Width -le 0 -or $r.Height -le 0) { throw "Invalid window rect for $hwnd" }
  $bmp = New-Object System.Drawing.Bitmap $r.Width, $r.Height
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $hdc = $g.GetHdc()
  $ok = [UIWin]::PrintWindow($hwnd, $hdc, 2)
  $g.ReleaseHdc($hdc); $g.Dispose()
  if (-not $ok) {
    $bmp.Dispose()
    throw "PrintWindow failed for $hwnd"
  }
  $bmp.Save($Path, [System.Drawing.Imaging.ImageFormat]::Png)
  $bmp.Dispose()
  return $Path
}

function Save-AppCrop {
  param(
    [Parameter(Mandatory)]$Window,
    [Parameter(Mandatory)][int]$X,
    [Parameter(Mandatory)][int]$Y,
    [Parameter(Mandatory)][int]$Width,
    [Parameter(Mandatory)][int]$Height,
    [Parameter(Mandatory)][string]$Path
  )
  $r = Get-AppRect $Window
  $full = New-Object System.Drawing.Bitmap $r.Width, $r.Height
  $g = [System.Drawing.Graphics]::FromImage($full)
  $hdc = $g.GetHdc()
  $ok = [UIWin]::PrintWindow([IntPtr]$Window.Hwnd, $hdc, 2)
  $g.ReleaseHdc($hdc); $g.Dispose()
  if (-not $ok) { $full.Dispose(); throw "PrintWindow failed" }
  $crop = New-Object System.Drawing.Bitmap $Width, $Height
  $g2 = [System.Drawing.Graphics]::FromImage($crop)
  $srcRect = New-Object System.Drawing.Rectangle $X, $Y, $Width, $Height
  $dstRect = New-Object System.Drawing.Rectangle 0, 0, $Width, $Height
  $g2.DrawImage($full, $dstRect, $srcRect, [System.Drawing.GraphicsUnit]::Pixel)
  $crop.Save($Path, [System.Drawing.Imaging.ImageFormat]::Png)
  $g2.Dispose(); $crop.Dispose(); $full.Dispose()
  return $Path
}

function Get-DirectoryChanges {
  param(
    [Parameter(Mandatory)][string]$Path,
    [Parameter(Mandatory)][datetime]$Since
  )
  if (-not (Test-Path -LiteralPath $Path)) {
    return [pscustomobject]@{ Path=$Path; Exists=$false; TotalFiles=0; Changed=0; Latest=$null }
  }
  $files = @(Get-ChildItem -LiteralPath $Path -Recurse -File -ErrorAction SilentlyContinue)
  $changed = @($files | Where-Object { $_.LastWriteTime -gt $Since })
  [pscustomobject]@{
    Path = $Path
    Exists = $true
    TotalFiles = $files.Count
    Changed = $changed.Count
    Latest = ($changed | Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty LastWriteTime)
  }
}

function Get-AppRegionHash {
  param(
    [Parameter(Mandatory)]$Window,
    [int]$X = 0,
    [int]$Y = 0,
    [int]$Width = 0,
    [int]$Height = 0
  )
  $r = Get-AppRect $Window
  if ($Width -le 0) { $Width = $r.Width }
  if ($Height -le 0) { $Height = $r.Height }
  $full = New-Object System.Drawing.Bitmap $r.Width, $r.Height
  $g = [System.Drawing.Graphics]::FromImage($full)
  $hdc = $g.GetHdc()
  $ok = [UIWin]::PrintWindow([IntPtr]$Window.Hwnd, $hdc, 2)
  $g.ReleaseHdc($hdc); $g.Dispose()
  if (-not $ok) { $full.Dispose(); throw "PrintWindow failed" }
  $crop = New-Object System.Drawing.Bitmap $Width, $Height
  $g2 = [System.Drawing.Graphics]::FromImage($crop)
  $g2.DrawImage($full, (New-Object System.Drawing.Rectangle 0,0,$Width,$Height), (New-Object System.Drawing.Rectangle $X,$Y,$Width,$Height), [System.Drawing.GraphicsUnit]::Pixel)
  $g2.Dispose()
  $ms = New-Object System.IO.MemoryStream
  $crop.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
  $crop.Dispose(); $full.Dispose()
  $sha = [System.Security.Cryptography.SHA256]::Create()
  $hash = [BitConverter]::ToString($sha.ComputeHash($ms.ToArray())).Replace('-','')
  $sha.Dispose(); $ms.Dispose()
  return $hash
}

function Click-At {
  param([Parameter(Mandatory)][int]$X, [Parameter(Mandatory)][int]$Y)
  [void][UIWin]::SetCursorPos($X, $Y)
  Start-Sleep -Milliseconds 100
  [UIWin]::mouse_event([UIWin]::MOUSEEVENTF_LEFTDOWN, 0, 0, 0, [UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [UIWin]::mouse_event([UIWin]::MOUSEEVENTF_LEFTUP, 0, 0, 0, [UIntPtr]::Zero)
  Start-Sleep -Milliseconds 250
}

function Move-At {
  param([Parameter(Mandatory)][int]$X, [Parameter(Mandatory)][int]$Y)
  [void][UIWin]::SetCursorPos($X, $Y)
  Start-Sleep -Milliseconds 300
}

function Move-AppRelative {
  param(
    [Parameter(Mandatory)]$Window,
    [Parameter(Mandatory)][int]$X,
    [Parameter(Mandatory)][int]$Y
  )
  $r = Get-AppRect $Window
  Move-At ($r.Left + $X) ($r.Top + $Y)
}

function Click-AppRelative {
  param(
    [Parameter(Mandatory)]$Window,
    [Parameter(Mandatory)][int]$X,
    [Parameter(Mandatory)][int]$Y
  )
  $r = Get-AppRect $Window
  Click-At ($r.Left + $X) ($r.Top + $Y)
}

function Click-AppPercent {
  param(
    [Parameter(Mandatory)]$Window,
    [Parameter(Mandatory)][double]$XPercent,
    [Parameter(Mandatory)][double]$YPercent
  )
  $r = Get-AppRect $Window
  $x = [int][Math]::Round($r.Width * $XPercent / 100)
  $y = [int][Math]::Round($r.Height * $YPercent / 100)
  Click-At ($r.Left + $x) ($r.Top + $y)
}

function Move-AppPercent {
  param(
    [Parameter(Mandatory)]$Window,
    [Parameter(Mandatory)][double]$XPercent,
    [Parameter(Mandatory)][double]$YPercent
  )
  $r = Get-AppRect $Window
  $x = [int][Math]::Round($r.Width * $XPercent / 100)
  $y = [int][Math]::Round($r.Height * $YPercent / 100)
  Move-At ($r.Left + $x) ($r.Top + $y)
}

function Scroll-AppPercent {
  param(
    [Parameter(Mandatory)]$Window,
    [Parameter(Mandatory)][double]$XPercent,
    [Parameter(Mandatory)][double]$YPercent,
    [Parameter(Mandatory)][int]$Delta
  )
  $r = Get-AppRect $Window
  $x = [int][Math]::Round($r.Width * $XPercent / 100)
  $y = [int][Math]::Round($r.Height * $YPercent / 100)
  Scroll-At ($r.Left + $x) ($r.Top + $y) $Delta
}

function Scroll-At {
  param(
    [Parameter(Mandatory)][int]$X,
    [Parameter(Mandatory)][int]$Y,
    [Parameter(Mandatory)][int]$Delta
  )
  [void][UIWin]::SetCursorPos($X, $Y)
  Start-Sleep -Milliseconds 100
  $dw = if ($Delta -lt 0) { [uint32](4294967296 + $Delta) } else { [uint32]$Delta }
  [UIWin]::mouse_event([UIWin]::MOUSEEVENTF_WHEEL, 0, 0, $dw, [UIntPtr]::Zero)
  Start-Sleep -Milliseconds 350
}

function Scroll-AppRelative {
  param(
    [Parameter(Mandatory)]$Window,
    [Parameter(Mandatory)][int]$X,
    [Parameter(Mandatory)][int]$Y,
    [Parameter(Mandatory)][int]$Delta
  )
  $r = Get-AppRect $Window
  Scroll-At ($r.Left + $X) ($r.Top + $Y) $Delta
}

function Send-Text {
  param([Parameter(Mandatory)][string]$Text)
  Set-Clipboard -Value $Text
  Start-Sleep -Milliseconds 150
  [System.Windows.Forms.SendKeys]::SendWait('^v')
  Start-Sleep -Milliseconds 250
}

function Press-Keys {
  param([Parameter(Mandatory)][string]$Keys)
  [System.Windows.Forms.SendKeys]::SendWait($Keys)
  Start-Sleep -Milliseconds 250
}

function Get-ForegroundWindow {
  $h = [UIWin]::GetForegroundWindow()
  $sb = New-Object System.Text.StringBuilder 256
  [void][UIWin]::GetWindowText($h,$sb,256)
  $procId = [uint32]0
  [void][UIWin]::GetWindowThreadProcessId($h,[ref]$procId)
  $p = Get-Process -Id $procId -ErrorAction SilentlyContinue
  [pscustomobject]@{ Hwnd=[int64]$h; Title=$sb.ToString(); Process=if ($p) { $p.ProcessName } else { '?' } }
}
