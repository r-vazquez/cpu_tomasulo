# Assembler for the RV32I subset the CPU decodes, plus the M extension
# multiply and divide.
#
#   powershell -File assemble.ps1 -Asm program1_sort.asm -OutDir ..\mem
#
# Writes two files:
#   <name>_words.hex  one 32 bit instruction per line, for reading
#   <name>.hex        one 128 bit cache line per line, four instructions with
#                     the lowest address in the least significant word, which
#                     is the order the instruction cache expects
#
# Supported
#   add sub and or xor slt mul div   rd, rs1, rs2
#   addi slti andi ori xori          rd, rs1, imm
#   lw                               rd, off(rs1)
#   sw                               rs2, off(rs1)
#   beq bne                          rs1, rs2, label
#   jal                              rd, label      or   jal label  (rd = x0)
#   nop                              addi x0, x0, 0
#
# Registers are written x0 to x31. A label is a name followed by a colon on a
# line of its own or in front of an instruction. Branch and jump offsets are
# worked out by the assembler, so the source says where it goes, not how far.

param(
    [string]$Asm    = 'program1_sort.asm',
    [string]$OutDir = '..\mem',
    [string]$Name   = 'program',
    [int]   $Lines  = 64        # instruction cache depth, in 128 bit lines
)

$ErrorActionPreference = 'Stop'

$R3 = @{   # rd, rs1, rs2        funct7, funct3
    'add' = @(0x00,0); 'sub' = @(0x20,0); 'slt' = @(0x00,2)
    'xor' = @(0x00,4); 'or'  = @(0x00,6); 'and' = @(0x00,7)
    'mul' = @(0x01,0); 'div' = @(0x01,4)
}
$I3 = @{   # rd, rs1, imm        funct3
    'addi' = 0; 'slti' = 2; 'xori' = 4; 'ori' = 6; 'andi' = 7
}
$BR = @{ 'beq' = 0; 'bne' = 1 }

function Get-Reg {
    param([string]$t)
    $t = $t.Trim().TrimEnd(',')
    if ($t -notmatch '^x(\d+)$') { throw "bad register '$t', registers are written x0 to x31" }
    $n = [int]$Matches[1]
    if ($n -gt 31) { throw "register out of range '$t'" }
    return [uint32]$n
}

$asmPath = Join-Path $PSScriptRoot $Asm
if (-not (Test-Path $asmPath)) { throw "assembly source not found: $asmPath" }

# ---- pass 1: strip comments, collect labels, remember each instruction -------
$insts  = New-Object System.Collections.Generic.List[object]
$labels = @{}
$lineNo = 0

foreach ($raw in Get-Content $asmPath) {
    $lineNo++
    $line = ($raw -replace '#.*$', '').Trim()
    while ($line -match '^([A-Za-z_][A-Za-z0-9_]*)\s*:\s*(.*)$') {
        $lbl = $Matches[1]
        if ($labels.ContainsKey($lbl)) { throw "line ${lineNo}: label '$lbl' defined twice" }
        $labels[$lbl] = $insts.Count * 4
        $line = $Matches[2].Trim()
    }
    if ($line -eq '') { continue }
    $insts.Add([pscustomobject]@{ Text = $line; Line = $lineNo; Addr = $insts.Count * 4 })
}

# ---- pass 2: encode ----------------------------------------------------------
function Resolve-Target {
    param($tok, $here, $lineNo)
    $tok = $tok.Trim()
    if ($labels.ContainsKey($tok)) { return [int]$labels[$tok] - [int]$here }
    if ($tok -match '^-?\d+$')     { return [int]$tok }
    throw "line ${lineNo}: unknown label '$tok'"
}

$words = New-Object System.Collections.Generic.List[uint32]

foreach ($ins in $insts) {
    $parts = $ins.Text -split '\s+', 2
    $mn    = $parts[0].ToLower()
    $rest  = if ($parts.Count -gt 1) { $parts[1] } else { '' }
    $ops   = @($rest -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' })

    try {
        if ($mn -eq 'nop') {
            $w = [uint32]0x00000013                      # addi x0, x0, 0
        }
        elseif ($R3.ContainsKey($mn)) {
            if ($ops.Count -ne 3) { throw "$mn needs 3 operands" }
            $rd = Get-Reg $ops[0]; $rs1 = Get-Reg $ops[1]; $rs2 = Get-Reg $ops[2]
            $f7 = [uint32]$R3[$mn][0]; $f3 = [uint32]$R3[$mn][1]
            $w  = ($f7 -shl 25) -bor ($rs2 -shl 20) -bor ($rs1 -shl 15) -bor `
                  ($f3 -shl 12) -bor ($rd -shl 7) -bor [uint32]0x33
        }
        elseif ($I3.ContainsKey($mn)) {
            if ($ops.Count -ne 3) { throw "$mn needs 3 operands" }
            $rd = Get-Reg $ops[0]; $rs1 = Get-Reg $ops[1]
            $imm = [int]$ops[2]
            if ($imm -lt -2048 -or $imm -gt 2047) { throw "immediate $imm out of 12 bit range" }
            $f3 = [uint32]$I3[$mn]
            $w  = ([uint32]($imm -band 0xFFF) -shl 20) -bor ($rs1 -shl 15) -bor `
                  ($f3 -shl 12) -bor ($rd -shl 7) -bor [uint32]0x13
        }
        elseif ($mn -eq 'lw') {
            if ($ops.Count -ne 2) { throw "lw needs 2 operands" }
            $rd = Get-Reg $ops[0]
            if ($ops[1] -notmatch '^(-?\d+)\s*\(\s*(x\d+)\s*\)$') { throw "bad address '$($ops[1])'" }
            $off = [int]$Matches[1]; $rs1 = Get-Reg $Matches[2]
            $w = ([uint32]($off -band 0xFFF) -shl 20) -bor ($rs1 -shl 15) -bor `
                 ([uint32]2 -shl 12) -bor ($rd -shl 7) -bor [uint32]0x03
        }
        elseif ($mn -eq 'sw') {
            if ($ops.Count -ne 2) { throw "sw needs 2 operands" }
            $rs2 = Get-Reg $ops[0]
            if ($ops[1] -notmatch '^(-?\d+)\s*\(\s*(x\d+)\s*\)$') { throw "bad address '$($ops[1])'" }
            $off = [int]$Matches[1]; $rs1 = Get-Reg $Matches[2]
            $u   = [uint32]($off -band 0xFFF)
            $w = ((($u -shr 5) -band 0x7F) -shl 25) -bor ($rs2 -shl 20) -bor ($rs1 -shl 15) -bor `
                 ([uint32]2 -shl 12) -bor (($u -band 0x1F) -shl 7) -bor [uint32]0x23
        }
        elseif ($BR.ContainsKey($mn)) {
            if ($ops.Count -ne 3) { throw "$mn needs 3 operands" }
            $rs1 = Get-Reg $ops[0]; $rs2 = Get-Reg $ops[1]
            $off = Resolve-Target $ops[2] $ins.Addr $ins.Line
            if ($off % 2 -ne 0)   { throw "branch offset $off is not even" }
            if ($off -lt -4096 -or $off -gt 4094) { throw "branch offset $off out of range" }
            $u  = [uint32]($off -band 0x1FFF)
            $f3 = [uint32]$BR[$mn]
            $w = ((($u -shr 12) -band 1) -shl 31) -bor ((($u -shr 5) -band 0x3F) -shl 25) -bor `
                 ($rs2 -shl 20) -bor ($rs1 -shl 15) -bor ($f3 -shl 12) -bor `
                 ((($u -shr 1) -band 0xF) -shl 8) -bor ((($u -shr 11) -band 1) -shl 7) -bor [uint32]0x63
        }
        elseif ($mn -eq 'jal' -or $mn -eq 'j') {
            if ($mn -eq 'j' -or $ops.Count -eq 1) {
                $rd = [uint32]0; $tgt = $ops[0]
            }
            else {
                if ($ops.Count -ne 2) { throw "jal needs 1 or 2 operands" }
                $rd = Get-Reg $ops[0]; $tgt = $ops[1]
            }
            $off = Resolve-Target $tgt $ins.Addr $ins.Line
            if ($off % 2 -ne 0) { throw "jump offset $off is not even" }
            $u = [uint32]($off -band 0x1FFFFF)
            $w = ((($u -shr 20) -band 1) -shl 31) -bor ((($u -shr 1) -band 0x3FF) -shl 21) -bor `
                 ((($u -shr 11) -band 1) -shl 20) -bor ((($u -shr 12) -band 0xFF) -shl 12) -bor `
                 ($rd -shl 7) -bor [uint32]0x6F
        }
        else { throw "unknown mnemonic '$mn'" }
    }
    catch { throw "line $($ins.Line): $($_.Exception.Message)  --  $($ins.Text)" }

    $words.Add([uint32]$w)
}

$outDirFull = if ([System.IO.Path]::IsPathRooted($OutDir)) { $OutDir }
              else { Join-Path $PSScriptRoot $OutDir }
if (-not (Test-Path $outDirFull)) { New-Item -ItemType Directory -Force $outDirFull | Out-Null }

$utf8 = New-Object System.Text.UTF8Encoding($false)

$wordLines = for ($i = 0; $i -lt $words.Count; $i++) { '{0:x8}' -f $words[$i] }
[System.IO.File]::WriteAllLines((Join-Path $outDirFull "${Name}_words.hex"), [string[]]$wordLines, $utf8)

$cacheLines = for ($i = 0; $i -lt $Lines; $i++) {
    $s = ''
    for ($k = 3; $k -ge 0; $k--) {
        $idx = $i * 4 + $k
        $v = if ($idx -lt $words.Count) { $words[$idx] } else { [uint32]0x00000013 }
        $s += '{0:x8}' -f $v
    }
    $s
}
[System.IO.File]::WriteAllLines((Join-Path $outDirFull "${Name}.hex"), [string[]]$cacheLines, $utf8)

$usedLines = [math]::Ceiling($words.Count / 4)
Write-Output "assembled $($words.Count) instructions, $usedLines of $Lines cache lines used"
foreach ($k in ($labels.Keys | Sort-Object { $labels[$_] })) {
    Write-Output ("  {0,-12} 0x{1:x3}" -f $k, $labels[$k])
}
