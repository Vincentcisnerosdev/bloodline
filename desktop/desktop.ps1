Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$dir = if ($PSScriptRoot) { $PSScriptRoot } elseif ($MyInvocation.MyCommand.Path) { Split-Path -Parent $MyInvocation.MyCommand.Path } else { (Get-Location).Path }
$exe = Join-Path $dir "vectorize.exe"

if (-not (Test-Path $exe)) {
    [System.Windows.Forms.MessageBox]::Show("vectorize.exe not found in $dir", "Blood Vectorize", "OK", "Error") | Out-Null
    exit 1
}

[System.Windows.Forms.Application]::EnableVisualStyles()

$bgDark   = [System.Drawing.Color]::FromArgb(16, 18, 24)
$bgPanel  = [System.Drawing.Color]::FromArgb(24, 27, 35)
$bgCard   = [System.Drawing.Color]::FromArgb(32, 36, 46)
$borderC  = [System.Drawing.Color]::FromArgb(46, 52, 66)
$fgText   = [System.Drawing.Color]::FromArgb(238, 241, 247)
$fgMuted  = [System.Drawing.Color]::FromArgb(150, 160, 178)
$accentC  = [System.Drawing.Color]::FromArgb(230, 62, 62)

$form = New-Object System.Windows.Forms.Form
$form.Text = "Bloodline"
try {
    $logoPng = Join-Path $dir "bloodline_logo.png"
    if (Test-Path $logoPng) {
        $bmp = [System.Drawing.Bitmap]::FromFile($logoPng)
        $form.Icon = [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
    }
} catch {}
$form.Size = New-Object System.Drawing.Size(1280, 780)
$form.MinimumSize = New-Object System.Drawing.Size(960, 600)
$form.StartPosition = "CenterScreen"
$form.BackColor = $bgDark
$form.ForeColor = $fgText
$form.AllowDrop = $true

# ── Top Toolbar ──
$toolbar = New-Object System.Windows.Forms.Panel
$toolbar.Dock = "Top"
$toolbar.Height = 52
$toolbar.BackColor = $bgPanel
$form.Controls.Add($toolbar)

$titleLbl = New-Object System.Windows.Forms.Label
$titleLbl.Text = "Bloodline"
$titleLbl.Font = New-Object System.Drawing.Font("Segoe UI", 12, [System.Drawing.FontStyle]::Bold)
$titleLbl.AutoSize = $true
$titleLbl.Location = New-Object System.Drawing.Point(16, 14)
$toolbar.Controls.Add($titleLbl)

$presetBox = New-Object System.Windows.Forms.ComboBox
$presetBox.DropDownStyle = "DropDownList"
$presetBox.Items.AddRange(@("logo", "icon", "illustration"))
$presetBox.SelectedIndex = 0
$presetBox.Location = New-Object System.Drawing.Point(175, 14)
$presetBox.Size = New-Object System.Drawing.Size(110, 26)
$presetBox.BackColor = $bgCard
$presetBox.ForeColor = $fgText
$toolbar.Controls.Add($presetBox)

function Make-Btn([string]$text, [int]$x, [int]$w, $bg) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $text
    $b.Location = New-Object System.Drawing.Point($x, 11)
    $b.Size = New-Object System.Drawing.Size($w, 30)
    $b.FlatStyle = "Flat"
    $b.FlatAppearance.BorderColor = $borderC
    $b.BackColor = $bg
    $b.ForeColor = $fgText
    return $b
}

$openBtn = Make-Btn "Open Image..." 300 106 $bgCard
$undoBtn = Make-Btn "Undo" 416 58 $bgCard; $undoBtn.Enabled = $false
$redoBtn = Make-Btn "Redo" 480 58 $bgCard; $redoBtn.Enabled = $false
$zoomOutBtn = Make-Btn "-" 554 32 $bgCard
$zoomLbl = New-Object System.Windows.Forms.Label
$zoomLbl.Text = "100%"
$zoomLbl.Location = New-Object System.Drawing.Point(590, 17)
$zoomLbl.Size = New-Object System.Drawing.Size(44, 20)
$zoomLbl.TextAlign = "MiddleCenter"
$zoomLbl.ForeColor = $fgMuted
$zoomInBtn = Make-Btn "+" 638 32 $bgCard
$zoomFitBtn = Make-Btn "Fit" 676 42 $bgCard
$saveBtn = Make-Btn "Save SVG..." 734 106 $accentC; $saveBtn.Enabled = $false
$toolbar.Controls.AddRange(@($openBtn, $undoBtn, $redoBtn, $zoomOutBtn, $zoomLbl, $zoomInBtn, $zoomFitBtn, $saveBtn))

# ── Status Bar ──
$status = New-Object System.Windows.Forms.StatusStrip
$status.BackColor = $bgPanel
$statusLabel = New-Object System.Windows.Forms.ToolStripStatusLabel
$statusLabel.Text = "Ready — drag and drop a logo, icon, or illustration onto the canvas."
$statusLabel.ForeColor = $fgMuted
$status.Items.Add($statusLabel) | Out-Null
$form.Controls.Add($status)

# ── Right Inspector Panel ──
$inspector = New-Object System.Windows.Forms.Panel
$inspector.Dock = "Right"
$inspector.Width = 270
$inspector.BackColor = $bgPanel
$inspector.Padding = New-Object System.Windows.Forms.Padding(12)
$form.Controls.Add($inspector)

$inspTitle = New-Object System.Windows.Forms.Label
$inspTitle.Text = "INSPECTOR & CORRECTIONS"
$inspTitle.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
$inspTitle.ForeColor = $fgMuted
$inspTitle.Location = New-Object System.Drawing.Point(12, 12)
$inspTitle.AutoSize = $true
$inspector.Controls.Add($inspTitle)

$palTitle = New-Object System.Windows.Forms.Label
$palTitle.Text = "Color Palette (click to recolor)"
$palTitle.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$palTitle.Location = New-Object System.Drawing.Point(12, 36)
$palTitle.AutoSize = $true
$inspector.Controls.Add($palTitle)

$palettePanel = New-Object System.Windows.Forms.FlowLayoutPanel
$palettePanel.Location = New-Object System.Drawing.Point(12, 60)
$palettePanel.Size = New-Object System.Drawing.Size(244, 185)
$palettePanel.AutoScroll = $true
$palettePanel.FlowDirection = "TopDown"
$palettePanel.WrapContents = $false
$palettePanel.BackColor = $bgDark
$palettePanel.BorderStyle = "FixedSingle"
$inspector.Controls.Add($palettePanel)

$removeBgBtn = New-Object System.Windows.Forms.Button
$removeBgBtn.Text = "Remove White Background"
$removeBgBtn.Location = New-Object System.Drawing.Point(12, 254)
$removeBgBtn.Size = New-Object System.Drawing.Size(244, 30)
$removeBgBtn.FlatStyle = "Flat"
$removeBgBtn.FlatAppearance.BorderColor = $borderC
$removeBgBtn.BackColor = $bgCard
$removeBgBtn.ForeColor = $fgText
$removeBgBtn.Enabled = $false
$inspector.Controls.Add($removeBgBtn)

$script:sliderTimer = New-Object System.Windows.Forms.Timer
$script:sliderTimer.Interval = 320
$script:sliderTimer.Add_Tick({
    $script:sliderTimer.Stop()
    if ($script:currentInput) { Run-Vectorize $script:currentInput }
})

function Make-Slider([string]$label, [int]$y, [int]$min, [int]$max, [int]$val, [string]$suffix) {
    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = "$label`: $val$suffix"
    $lbl.Location = New-Object System.Drawing.Point(12, $y)
    $lbl.AutoSize = $true
    $lbl.ForeColor = $fgMuted
    $inspector.Controls.Add($lbl)

    $tb = New-Object System.Windows.Forms.TrackBar
    $tb.Minimum = $min
    $tb.Maximum = $max
    $tb.Value = $val
    $tb.TickStyle = "None"
    $tb.AutoSize = $false
    $tb.Location = New-Object System.Drawing.Point(10, ($y + 20))
    $tb.Size = New-Object System.Drawing.Size(246, 26)
    $tb.BackColor = $bgPanel
    $inspector.Controls.Add($tb)
    $lbl.BringToFront()

    $tb.Tag = @{ Label = $lbl; Title = $label; Suffix = $suffix }
    $tb.Add_Scroll({
        $meta = $this.Tag
        $meta.Label.Text = "$($meta.Title): $($this.Value)$($meta.Suffix)"
        $script:sliderTimer.Stop()
        $script:sliderTimer.Start()
    })

    return @{ Track = $tb; Label = $lbl; Suffix = $suffix; Title = $label }
}

$slColors   = Make-Slider "Colors" 298 2 24 8 ""
$slDespeck  = Make-Slider "Despeckle (px)" 356 1 40 8 " px"
$slSmooth   = Make-Slider "Smoothness" 414 0 100 55 "%"
$slCorner   = Make-Slider "Corner Angle" 472 20 120 55 " deg"

$script:smoothLevel = 2
$smoothNames = @("Sharp (0%)", "Medium (45%)", "Smooth (75%)", "Ultra (100%)")
$smoothVals  = @(0, 45, 75, 100)
$smoothEps   = @(0.5, 0.9, 1.2, 2.0)

$smoothBtn = New-Object System.Windows.Forms.Button
$smoothBtn.Text = "Smoothness: Smooth (75%)"
$smoothBtn.Location = New-Object System.Drawing.Point(12, 534)
$smoothBtn.Size = New-Object System.Drawing.Size(244, 30)
$smoothBtn.FlatStyle = "Flat"
$smoothBtn.FlatAppearance.BorderColor = $borderC
$smoothBtn.BackColor = $bgCard
$smoothBtn.ForeColor = $fgText
$smoothBtn.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
$smoothBtn.Add_Click({
    $script:smoothLevel = ($script:smoothLevel + 1) % 4
    $lblText = $smoothNames[$script:smoothLevel]
    $smoothBtn.Text = "Smoothness: $lblText"
    $slSmooth.Track.Value = $smoothVals[$script:smoothLevel]
    $slSmooth.Label.Text = "Smoothness: $($slSmooth.Track.Value)%"
    if ($script:currentInput) { Run-Vectorize $script:currentInput }
})
$inspector.Controls.Add($smoothBtn)

$retraceBtn = New-Object System.Windows.Forms.Button
$retraceBtn.Text = "Re-Trace with Settings"
$retraceBtn.Location = New-Object System.Drawing.Point(12, 570)
$retraceBtn.Size = New-Object System.Drawing.Size(244, 34)
$retraceBtn.FlatStyle = "Flat"
$retraceBtn.FlatAppearance.BorderSize = 0
$retraceBtn.BackColor = $accentC
$retraceBtn.ForeColor = [System.Drawing.Color]::White
$retraceBtn.Font = New-Object System.Drawing.Font("Segoe UI", 9.5, [System.Drawing.FontStyle]::Bold)
$retraceBtn.Enabled = $false
$inspector.Controls.Add($retraceBtn)

# ── 50/50 Split Canvas ──
$split = New-Object System.Windows.Forms.SplitContainer
$split.Dock = "Fill"
$split.BackColor = $borderC
$split.SplitterWidth = 4
$form.Controls.Add($split)
$split.BringToFront()

$leftTitle = New-Object System.Windows.Forms.Label
$leftTitle.Text = "   ORIGINAL RASTER  (drop image here)"
$leftTitle.Dock = "Top"
$leftTitle.Height = 28
$leftTitle.TextAlign = "MiddleLeft"
$leftTitle.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
$leftTitle.ForeColor = $fgMuted
$leftTitle.BackColor = $bgPanel
$split.Panel1.Controls.Add($leftTitle)

$picBox = New-Object System.Windows.Forms.PictureBox
$picBox.Dock = "Fill"
$picBox.SizeMode = "Zoom"
$picBox.BackColor = $bgDark
$picBox.AllowDrop = $true
$split.Panel1.Controls.Add($picBox)
$picBox.BringToFront()

$script:previewBgMode = "dark"
$script:previewBgColor = "#2a3140"
$script:showNodes = $false

$rightBar = New-Object System.Windows.Forms.Panel
$rightBar.Dock = "Top"
$rightBar.Height = 28
$rightBar.BackColor = $bgPanel
$split.Panel2.Controls.Add($rightBar)

$rightTitle = New-Object System.Windows.Forms.Label
$rightTitle.Text = "   VECTORIZED SVG PREVIEW"
$rightTitle.Dock = "Left"
$rightTitle.Width = 200
$rightTitle.TextAlign = "MiddleLeft"
$rightTitle.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
$rightTitle.ForeColor = $fgMuted
$rightTitle.BackColor = $bgPanel
$rightBar.Controls.Add($rightTitle)

function Make-BgBtn([string]$text, [int]$w) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $text
    $b.Dock = "Right"
    $b.Width = $w
    $b.FlatStyle = "Flat"
    $b.FlatAppearance.BorderColor = $borderC
    $b.BackColor = $bgCard
    $b.ForeColor = $fgText
    $b.Font = New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold)
    return $b
}

$nodesBtn   = Make-BgBtn "Nodes" 50
$bgColorBtn = Make-BgBtn "Color..." 58
$bgLightBtn = Make-BgBtn "Light" 48
$bgDarkBtn  = Make-BgBtn "Dark" 48
$rightBar.Controls.Add($bgDarkBtn)
$rightBar.Controls.Add($bgLightBtn)
$rightBar.Controls.Add($bgColorBtn)
$rightBar.Controls.Add($nodesBtn)

$nodesBtn.Add_Click({
    $script:showNodes = -not $script:showNodes
    $nodesBtn.BackColor = if ($script:showNodes) { $accentC } else { $bgCard }
    Render-SvgPreview
})

$bgDarkBtn.Add_Click({ $script:previewBgMode = "dark"; Render-SvgPreview })
$bgLightBtn.Add_Click({ $script:previewBgMode = "light"; Render-SvgPreview })
$bgColorBtn.Add_Click({
    $cd = New-Object System.Windows.Forms.ColorDialog
    $cd.FullOpen = $true
    if ($cd.ShowDialog() -eq "OK") {
        $script:previewBgColor = ("#{0:x2}{1:x2}{2:x2}" -f $cd.Color.R, $cd.Color.G, $cd.Color.B)
        $script:previewBgMode = "color"
        Render-SvgPreview
    }
})

$svgView = New-Object System.Windows.Forms.WebBrowser
$svgView.Dock = "Fill"
$svgView.ScriptErrorsSuppressed = $true
$svgView.ScrollBarsEnabled = $false
$split.Panel2.Controls.Add($svgView)
$svgView.BringToFront()

function Center-Split {
    if ($split.Width -gt 200) {
        $split.SplitterDistance = [int]($split.Width / 2)
    }
}
$form.Add_Shown({ Center-Split })
$form.Add_Resize({ Center-Split })

# ── State & History ──
$script:zoomLevel = 1.0
$script:currentInput = $null
$script:currentSvg = ""
$script:layers = @()  # array of @{ color="#rrggbb"; d="..."; visible=$true }
$script:svgHeader = ""
$script:undoStack = New-Object System.Collections.Generic.List[string]
$script:redoStack = New-Object System.Collections.Generic.List[string]

function Apply-Zoom([double]$z) {
    if ($z -lt 0.25) { $z = 0.25 }
    if ($z -gt 8.0)  { $z = 8.0 }
    $script:zoomLevel = [Math]::Round($z, 2)
    $pct = [int]($script:zoomLevel * 100)
    $zoomLbl.Text = "${pct}%"
    try {
        if ($svgView.Document -and $svgView.Document.Body) {
            $svg = $svgView.Document.GetElementsByTagName("svg")
            if ($svg.Count -gt 0) {
                $svg[0].Style = "transform: scale($($script:zoomLevel)); transform-origin: center center; max-width:100%; max-height:100%; width:auto; height:auto;"
            }
        }
    } catch {}
    if ($picBox.Image) {
        if ($script:zoomLevel -eq 1.0) {
            $picBox.SizeMode = "Zoom"
            $picBox.Dock = "Fill"
        } else {
            $picBox.SizeMode = "Zoom"
            $picBox.Dock = "None"
            $w = [int]($split.Panel1.ClientSize.Width * $script:zoomLevel)
            $h = [int](($split.Panel1.ClientSize.Height - 28) * $script:zoomLevel)
            $picBox.Size = New-Object System.Drawing.Size($w, $h)
            $picBox.Location = New-Object System.Drawing.Point([int](($split.Panel1.ClientSize.Width - $w) / 2), [int](28 + ($split.Panel1.ClientSize.Height - 28 - $h) / 2))
        }
    }
}

$zoomInBtn.Add_Click({ Apply-Zoom ($script:zoomLevel * 1.25) })
$zoomOutBtn.Add_Click({ Apply-Zoom ($script:zoomLevel / 1.25) })
$zoomFitBtn.Add_Click({ Apply-Zoom 1.0 })

$script:isPanning = $false
$script:panStart = New-Object System.Drawing.Point(0, 0)
$script:panOffset = New-Object System.Drawing.Point(0, 0)

$picBox.Add_MouseDown({
    if ($_.Button -eq [System.Windows.Forms.MouseButtons]::Left -and $script:zoomLevel -ne 1.0) {
        $script:isPanning = $true
        $script:panStart = $_.Location
        $picBox.Cursor = [System.Windows.Forms.Cursors]::SizeAll
    }
})
$picBox.Add_MouseMove({
    if ($script:isPanning) {
        $dx = $_.X - $script:panStart.X
        $dy = $_.Y - $script:panStart.Y
        $picBox.Location = New-Object System.Drawing.Point(($picBox.Left + $dx), ($picBox.Top + $dy))
    }
})
$picBox.Add_MouseUp({
    $script:isPanning = $false
    $picBox.Cursor = [System.Windows.Forms.Cursors]::Default
})

$wheelHandler = {
    if ($_.Delta -gt 0) { Apply-Zoom ($script:zoomLevel * 1.15) }
    else { Apply-Zoom ($script:zoomLevel / 1.15) }
}
$form.Add_MouseWheel($wheelHandler)
$picBox.Add_MouseWheel($wheelHandler)
$split.Panel1.Add_MouseWheel($wheelHandler)
$split.Panel2.Add_MouseWheel($wheelHandler)

function Build-SvgFromLayers {
    if (-not $script:svgHeader) { return "" }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine($script:svgHeader)
    foreach ($l in $script:layers) {
        if ($l.visible) {
            [void]$sb.AppendLine("  <path fill=`"$($l.color)`" fill-rule=`"evenodd`" d=`"$($l.d)`" />")
        }
    }
    [void]$sb.AppendLine("</svg>")
    return $sb.ToString()
}

function Render-SvgPreview {
    $script:currentSvg = Build-SvgFromLayers
    if (-not $script:currentSvg) {
        $svgView.DocumentText = "<!doctype html><html><head><meta http-equiv='X-UA-Compatible' content='IE=edge'><style>html,body{margin:0;height:100%;background:#101218;display:flex;align-items:center;justify-content:center;color:#96a0b2;font-family:Segoe UI,sans-serif;font-size:13px;}</style></head><body>SVG preview will appear here</body></html>"
        return
    }
    $bgCss = if ($script:previewBgMode -eq "light") {
        "background:#e8eaef;background-image:linear-gradient(45deg,#ffffff 25%,transparent 25%),linear-gradient(-45deg,#ffffff 25%,transparent 25%),linear-gradient(45deg,transparent 75%,#ffffff 75%),linear-gradient(-45deg,transparent 75%,#ffffff 75%);background-size:20px 20px;background-position:0 0,0 10px,10px -10px,-10px 0;"
    } elseif ($script:previewBgMode -eq "color") {
        "background:$($script:previewBgColor);"
    } else {
        "background:#101218;background-image:linear-gradient(45deg,#181b23 25%,transparent 25%),linear-gradient(-45deg,#181b23 25%,transparent 25%),linear-gradient(45deg,transparent 75%,#181b23 75%),linear-gradient(-45deg,transparent 75%,#181b23 75%);background-size:20px 20px;background-position:0 0,0 10px,10px -10px,-10px 0;"
    }
    $renderSvg = $script:currentSvg
    if ($script:showNodes -and $script:layers.Count -gt 0) {
        $ov = New-Object System.Text.StringBuilder
        [void]$ov.AppendLine('<g pointer-events="none">')
        foreach ($l in $script:layers) {
            if (-not $l.visible) { continue }
            [void]$ov.AppendLine("  <path fill=`"none`" stroke=`"#e2e8f0`" stroke-width=`"0.9`" stroke-opacity=`"0.85`" d=`"$($l.d)`" />")
            $ms = [regex]::Matches($l.d, 'M\s*([0-9.-]+)\s+([0-9.-]+)')
            foreach ($m in $ms) {
                $px = [double]$m.Groups[1].Value - 1.5
                $py = [double]$m.Groups[2].Value - 1.5
                [void]$ov.AppendLine("  <rect x=`"$px`" y=`"$py`" width=`"3`" height=`"3`" fill=`"#cbd5e1`" stroke=`"#0f172a`" stroke-width=`"0.4`" />")
            }
            $cs = [regex]::Matches($l.d, 'C\s*[0-9.-]+\s+[0-9.-]+\s+[0-9.-]+\s+[0-9.-]+\s+([0-9.-]+)\s+([0-9.-]+)')
            foreach ($c in $cs) {
                $px = [double]$c.Groups[1].Value - 1.5
                $py = [double]$c.Groups[2].Value - 1.5
                [void]$ov.AppendLine("  <rect x=`"$px`" y=`"$py`" width=`"3`" height=`"3`" fill=`"#cbd5e1`" stroke=`"#0f172a`" stroke-width=`"0.4`" />")
            }
        }
        [void]$ov.AppendLine('</g></svg>')
        $renderSvg = $script:currentSvg -replace '</svg>\s*$', $ov.ToString()
    }
    $svgView.DocumentText = "<!doctype html><html><head><meta http-equiv='X-UA-Compatible' content='IE=edge'><style>html,body{margin:0;height:100%;width:100%;${bgCss}display:flex;align-items:center;justify-content:center;overflow:hidden;padding:16px;box-sizing:border-box;cursor:grab;user-select:none;}svg{max-width:100%;max-height:100%;width:auto;height:auto;transform-origin:center center;}</style></head><body>$renderSvg<script>var z=1,px=0,py=0,drag=false,sx=0,sy=0;function upd(){var s=document.getElementsByTagName('svg')[0];if(s){s.style.transform='translate('+px+'px,'+py+'px) scale('+z+')';}}window.onmousewheel=function(e){var d=e.wheelDelta||-e.deltaY;z=Math.max(0.25,Math.min(8,z*(d>0?1.15:0.87)));upd();return false;};document.onmousedown=function(e){drag=true;sx=e.clientX-px;sy=e.clientY-py;document.body.style.cursor='grabbing';};document.onmousemove=function(e){if(!drag)return;px=e.clientX-sx;py=e.clientY-sy;upd();};document.onmouseup=function(){drag=false;document.body.style.cursor='grab';};document.ondblclick=function(){z=1;px=0;py=0;upd();};</script></body></html>"
    $kb = [Math]::Round([System.Text.Encoding]::UTF8.GetByteCount($script:currentSvg) / 1024, 1)
    $vis = ($script:layers | Where-Object { $_.visible }).Count
    $pts = ([regex]::Matches($script:currentSvg, '[MC]')).Count
    $statusLabel.Text = "Ready · $kb KB · $pts points · $vis visible layer(s) of $($script:layers.Count)  |  Made by Vincent Cisneros"
}

function Push-UndoState {
    $snap = ($script:layers | ConvertTo-Json -Compress)
    $script:undoStack.Add($snap)
    $script:redoStack.Clear()
    $undoBtn.Enabled = ($script:undoStack.Count -gt 0)
    $redoBtn.Enabled = $false
}

function Parse-SvgToLayers([string]$svgText) {
    $headerMatch = [regex]::Match($svgText, '<svg[^>]*>')
    $script:svgHeader = if ($headerMatch.Success) { $headerMatch.Value } else { '<svg xmlns="http://www.w3.org/2000/svg">' }
    $list = @()
    $matches = [regex]::Matches($svgText, '<path\s+fill="([^"]+)"\s+fill-rule="evenodd"\s+d="([^"]+)"\s*/>')
    foreach ($m in $matches) {
        $list += [pscustomobject]@{
            color   = $m.Groups[1].Value
            d       = $m.Groups[2].Value
            visible = $true
        }
    }
    $script:layers = $list
}

function Refresh-PaletteUI {
    $palettePanel.Controls.Clear()
    for ($i = 0; $i -lt $script:layers.Count; $i++) {
        $idx = $i
        $layer = $script:layers[$idx]

        $row = New-Object System.Windows.Forms.Panel
        $row.Size = New-Object System.Drawing.Size(222, 30)
        $row.Margin = New-Object System.Windows.Forms.Padding(2, 2, 2, 2)
        $row.BackColor = $bgCard

        $chk = New-Object System.Windows.Forms.CheckBox
        $chk.Checked = [bool]$layer.visible
        $chk.Tag = $idx
        $chk.Location = New-Object System.Drawing.Point(6, 6)
        $chk.Size = New-Object System.Drawing.Size(18, 18)
        $chk.Add_CheckedChanged({
            $i = [int]$this.Tag
            Push-UndoState
            $script:layers[$i].visible = $this.Checked
            Render-SvgPreview
        })
        $row.Controls.Add($chk)

        $swatch = New-Object System.Windows.Forms.Button
        $swatch.Tag = $idx
        $swatch.Location = New-Object System.Drawing.Point(28, 5)
        $swatch.Size = New-Object System.Drawing.Size(28, 20)
        $swatch.FlatStyle = "Flat"
        $swatch.FlatAppearance.BorderColor = $borderC
        try {
            $swatch.BackColor = [System.Drawing.ColorTranslator]::FromHtml($layer.color)
        } catch {
            $swatch.BackColor = [System.Drawing.Color]::Gray
        }
        $swatch.Add_Click({
            $i = [int]$this.Tag
            $cd = New-Object System.Windows.Forms.ColorDialog
            $cd.Color = $this.BackColor
            $cd.FullOpen = $true
            if ($cd.ShowDialog() -eq "OK") {
                Push-UndoState
                $hex = ("#{0:x2}{1:x2}{2:x2}" -f $cd.Color.R, $cd.Color.G, $cd.Color.B)
                $script:layers[$i].color = $hex
                Refresh-PaletteUI
                Render-SvgPreview
            }
        })
        $row.Controls.Add($swatch)

        $hexLbl = New-Object System.Windows.Forms.Label
        $hexLbl.Text = $layer.color
        $hexLbl.Location = New-Object System.Drawing.Point(62, 7)
        $hexLbl.AutoSize = $true
        $hexLbl.ForeColor = $fgText
        $hexLbl.Font = New-Object System.Drawing.Font("Consolas", 8.5)
        $row.Controls.Add($hexLbl)

        $delBtn = New-Object System.Windows.Forms.Button
        $delBtn.Text = "X"
        $delBtn.Tag = $idx
        $delBtn.Location = New-Object System.Drawing.Point(194, 4)
        $delBtn.Size = New-Object System.Drawing.Size(22, 22)
        $delBtn.FlatStyle = "Flat"
        $delBtn.FlatAppearance.BorderSize = 0
        $delBtn.BackColor = [System.Drawing.Color]::FromArgb(65, 32, 36)
        $delBtn.ForeColor = $fgText
        $delBtn.Font = New-Object System.Drawing.Font("Segoe UI", 7.5, [System.Drawing.FontStyle]::Bold)
        $delBtn.Add_Click({
            $i = [int]$this.Tag
            Push-UndoState
            $newList = @()
            for ($k = 0; $k -lt $script:layers.Count; $k++) {
                if ($k -ne $i) { $newList += $script:layers[$k] }
            }
            $script:layers = $newList
            Refresh-PaletteUI
            Render-SvgPreview
        })
        $row.Controls.Add($delBtn)

        $palettePanel.Controls.Add($row)
    }
}

function Apply-PresetSliders([string]$preset) {
    if ($preset -eq "icon") {
        $slColors.Track.Value = 4;  $slDespeck.Track.Value = 4;  $slSmooth.Track.Value = 45; $slCorner.Track.Value = 50
    } elseif ($preset -eq "illustration") {
        $slColors.Track.Value = 16; $slDespeck.Track.Value = 10; $slSmooth.Track.Value = 65; $slCorner.Track.Value = 60
    } else {
        $slColors.Track.Value = 8;  $slDespeck.Track.Value = 8;  $slSmooth.Track.Value = 55; $slCorner.Track.Value = 55
    }
    $slColors.Label.Text  = "Colors: $($slColors.Track.Value)"
    $slDespeck.Label.Text = "Despeckle (px): $($slDespeck.Track.Value) px"
    $slSmooth.Label.Text  = "Smoothness: $($slSmooth.Track.Value)%"
    $slCorner.Label.Text  = "Corner Angle: $($slCorner.Track.Value) deg"
}

function Run-Vectorize([string]$inputPath, [bool]$removeBg = $false) {
    if (-not (Test-Path $inputPath)) { return }
    $script:currentInput = $inputPath
    $preset = [string]$presetBox.SelectedItem
    $colors = $slColors.Track.Value
    $minArea = $slDespeck.Track.Value
    $smooth = [Math]::Round($slSmooth.Track.Value / 100.0, 2)
    $corner = $slCorner.Track.Value

    $statusLabel.Text = "Vectorizing $([System.IO.Path]::GetFileName($inputPath)) (colors=$colors, despeckle=${minArea}px)..."
    $form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
    $form.Refresh()

    try {
        $oldImg = $picBox.Image
        $bytes = [System.IO.File]::ReadAllBytes($inputPath)
        $ms = New-Object System.IO.MemoryStream(,$bytes)
        $picBox.Image = [System.Drawing.Image]::FromStream($ms)
        if ($oldImg) { $oldImg.Dispose() }
    } catch {}

    $id = [Guid]::NewGuid().ToString("N")
    $outFile = Join-Path $env:TEMP "bv_win_$id.svg"

    try {
        $simp = $smoothEps[$script:smoothLevel]
        if ($removeBg) {
            $output = & $exe $inputPath $outFile $preset --colors $colors --min-area $minArea --simplify $simp --smooth $smooth --corner $corner --remove-bg 2>&1
        } else {
            $output = & $exe $inputPath $outFile $preset --colors $colors --min-area $minArea --simplify $simp --smooth $smooth --corner $corner 2>&1
        }
        if (Test-Path $outFile) {
            $svgText = [System.IO.File]::ReadAllText($outFile)
            Remove-Item $outFile -ErrorAction SilentlyContinue
            $script:undoStack.Clear()
            $script:redoStack.Clear()
            $undoBtn.Enabled = $false
            $redoBtn.Enabled = $false
            Parse-SvgToLayers $svgText
            Refresh-PaletteUI
            Render-SvgPreview
            $saveBtn.Enabled = $true
            $removeBgBtn.Enabled = $true
            $retraceBtn.Enabled = $true
        } else {
            $statusLabel.Text = "Failed: $output"
        }
    } finally {
        $form.Cursor = [System.Windows.Forms.Cursors]::Default
    }
}

# ── Events ──
$dragEnter = {
    if ($_.Data.GetDataPresent([System.Windows.Forms.DataFormats]::FileDrop)) {
        $_.Effect = [System.Windows.Forms.DragDropEffects]::Copy
    }
}
$dragDrop = {
    $files = $_.Data.GetData([System.Windows.Forms.DataFormats]::FileDrop)
    if ($files -and $files.Length -gt 0) { Run-Vectorize $files[0] }
}
$form.Add_DragEnter($dragEnter); $form.Add_DragDrop($dragDrop)
$picBox.Add_DragEnter($dragEnter); $picBox.Add_DragDrop($dragDrop)

$presetBox.Add_SelectedIndexChanged({
    Apply-PresetSliders ([string]$presetBox.SelectedItem)
    if ($script:currentInput) { Run-Vectorize $script:currentInput }
})

$retraceBtn.Add_Click({
    if ($script:currentInput) { Run-Vectorize $script:currentInput }
})

$removeBgBtn.Add_Click({
    if (-not $script:currentInput) { return }
    Run-Vectorize $script:currentInput $true
    $statusLabel.Text = "Removed outer background with flood-fill (interior white shapes preserved)."
})

$undoBtn.Add_Click({
    if ($script:undoStack.Count -eq 0) { return }
    $script:redoStack.Add(($script:layers | ConvertTo-Json -Compress))
    $last = $script:undoStack[$script:undoStack.Count - 1]
    $script:undoStack.RemoveAt($script:undoStack.Count - 1)
    $parsed = $last | ConvertFrom-Json
    $script:layers = if ($parsed -is [array]) { $parsed } else { @($parsed) }
    $undoBtn.Enabled = ($script:undoStack.Count -gt 0)
    $redoBtn.Enabled = ($script:redoStack.Count -gt 0)
    Refresh-PaletteUI
    Render-SvgPreview
})

$redoBtn.Add_Click({
    if ($script:redoStack.Count -eq 0) { return }
    $script:undoStack.Add(($script:layers | ConvertTo-Json -Compress))
    $last = $script:redoStack[$script:redoStack.Count - 1]
    $script:redoStack.RemoveAt($script:redoStack.Count - 1)
    $parsed = $last | ConvertFrom-Json
    $script:layers = if ($parsed -is [array]) { $parsed } else { @($parsed) }
    $undoBtn.Enabled = ($script:undoStack.Count -gt 0)
    $redoBtn.Enabled = ($script:redoStack.Count -gt 0)
    Refresh-PaletteUI
    Render-SvgPreview
})

$openBtn.Add_Click({
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Filter = "Images|*.png;*.jpg;*.jpeg;*.webp;*.bmp;*.gif;*.tga;*.tif;*.tiff|All files|*.*"
    if ($dlg.ShowDialog() -eq "OK") { Run-Vectorize $dlg.FileName }
})

$saveBtn.Add_Click({
    if (-not $script:currentSvg) { return }
    $dlg = New-Object System.Windows.Forms.SaveFileDialog
    $dlg.Filter = "SVG Files|*.svg"
    if ($script:currentInput) {
        $dlg.FileName = [System.IO.Path]::GetFileNameWithoutExtension($script:currentInput) + ".svg"
    }
    if ($dlg.ShowDialog() -eq "OK") {
        [System.IO.File]::WriteAllText($dlg.FileName, $script:currentSvg)
        $statusLabel.Text = "Saved edited SVG to $($dlg.FileName)"
    }
})

Render-SvgPreview
[void]$form.ShowDialog()
