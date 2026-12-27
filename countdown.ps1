# =====================================================================
#  Vacation work countdown  -  run:  .\countdown.ps1
#  Optional: .\countdown.ps1 -Now '2027-05-01 10:00'  (test another date)
# =====================================================================
param([datetime]$Now = (Get-Date))

# ---------------- SETTINGS ----------------
$Start    = [datetime]'2026-12-27'   # first day back at work
$Vacation = [datetime]'2027-11-01'   # first day of vacation (not worked)
$BreakMinutesFullDay = 0             # unpaid break per full day
$Holidays = @()                      # e.g. @('2027-03-20','2027-06-16')

# Index = day of week (0=Sunday ... 6=Saturday). Hours in decimal (8.5 = 8:30)
$Schedule = @(
    @(8.5, 18),     # Sunday
    @(8.5, 18),     # Monday
    @(8.5, 18),     # Tuesday
    @(8.5, 18),     # Wednesday
    @(8.5, 18),     # Thursday
    $null,          # Friday   - OFF
    @(8.5, 13.5)    # Saturday - half day till 1:30 PM
)
# ------------------------------------------

$today = $Now.Date
$total = 0.0; $left = 0.0
$daysLeft = 0; $fullLeft = 0; $halfLeft = 0; $offLeft = 0; $holLeft = 0
$months = [ordered]@{}

for ($d = $Start; $d -lt $Vacation; $d = $d.AddDays(1)) {
    $mk = $d.ToString('MMM yyyy')
    if (-not $months.Contains($mk)) { $months[$mk] = [pscustomobject]@{Month=$mk; Days=0; Full=0; Half=0; Hours=0.0; Left=0.0} }
    $m = $months[$mk]
    $s = $Schedule[[int]$d.DayOfWeek]

    if ($Holidays -contains $d.ToString('yyyy-MM-dd')) { if ($d -ge $today) { $holLeft++ }; continue }
    if ($null -eq $s) { if ($d -ge $today) { $offLeft++ }; continue }

    $span   = $s[1] - $s[0]
    $isHalf = $span -lt 6
    $hours  = if ($isHalf) { $span } else { $span - $BreakMinutesFullDay / 60 }
    $from   = $d.AddHours($s[0]); $to = $d.AddHours($s[1])

    $dayLeft = 0.0
    if ($Now -lt $to) {
        $begin   = if ($Now -gt $from) { $Now } else { $from }
        $dayLeft = ($to - $begin).TotalHours * ($hours / $span)
        $daysLeft++
        if ($isHalf) { $halfLeft++ } else { $fullLeft++ }
    }
    $total += $hours; $left += $dayLeft
    $m.Days++; $m.Hours += $hours; $m.Left += $dayLeft
    if ($isHalf) { $m.Half++ } else { $m.Full++ }
}

$weekHours = 0; foreach ($s in $Schedule) { if ($s) { $weekHours += $s[1] - $s[0] } }
$cal  = $Vacation - $Now
$done = $total - $left
$pct  = if ($total) { $done / $total * 100 } else { 0 }

# ---------------- OUTPUT ----------------
$line = '=' * 62
Write-Host ''
Write-Host $line -ForegroundColor DarkYellow
Write-Host '   NEXT VACATION: ' -NoNewline -ForegroundColor DarkYellow
Write-Host $Vacation.ToString('dddd, dd MMMM yyyy') -ForegroundColor White
Write-Host $line -ForegroundColor DarkYellow
Write-Host ('   Time left      : {0} days {1} h {2} min' -f [int][math]::Floor($cal.TotalDays), $cal.Hours, $cal.Minutes) -ForegroundColor Cyan
Write-Host ''
Write-Host ('   Work days left : {0}' -f $daysLeft) -ForegroundColor Green
Write-Host ('      Full days   : {0}   (Sun-Thu, 8:30 AM - 6:00 PM)' -f $fullLeft)
Write-Host ('      Half days   : {0}   (Sat, 8:30 AM - 1:30 PM)' -f $halfLeft)
Write-Host ('      Fridays off : {0}' -f $offLeft)
if ($Holidays.Count) { Write-Host ('      Holidays    : {0}' -f $holLeft) }
Write-Host ''
Write-Host ('   Work hours left: {0:N2} h   (~{1:N1} work weeks of {2} h)' -f $left, ($left / $weekHours), $weekHours) -ForegroundColor Green
Write-Host ('   Total stretch  : {0:N1} h   done {1:N1} h' -f $total, $done)

$w = 40; $fill = [int]([math]::Round($pct / 100 * $w))
Write-Host '   Progress       : [' -NoNewline
Write-Host ('#' * $fill) -NoNewline -ForegroundColor Green
Write-Host ('-' * ($w - $fill)) -NoNewline -ForegroundColor DarkGray
Write-Host ('] {0:N1}%' -f $pct)

Write-Host ''
Write-Host '   Month        Days  Full  Half    Hours   Hours left' -ForegroundColor DarkGray
Write-Host ('   ' + '-' * 54) -ForegroundColor DarkGray
foreach ($m in $months.Values) {
    $color = if ($m.Left -eq 0) { 'DarkGray' } elseif ($m.Month -eq $Now.ToString('MMM yyyy')) { 'Yellow' } else { 'White' }
    Write-Host ('   {0,-10} {1,6} {2,5} {3,5} {4,8:N1} {5,12:N1}' -f $m.Month, $m.Days, $m.Full, $m.Half, $m.Hours, $m.Left) -ForegroundColor $color
}
Write-Host ''
