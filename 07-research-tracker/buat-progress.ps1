
# ==========================================
# RESEARCH TRACKER - MUFRADAPLAY
# Menghitung progres penulisan Bab I - V
# ==========================================

$source = Join-Path $PSScriptRoot "progress-bab.md"
$output = Join-Path $PSScriptRoot "progress-ringkasan.md"

# Periksa file sumber
if (-not (Test-Path -LiteralPath $source)) {
    Write-Host "File progress-bab.md tidak ditemukan!" -ForegroundColor Red
    exit 1
}

# Baca seluruh baris
$lines = Get-Content -LiteralPath $source -Encoding UTF8

$results = @()

$currentChapter = $null
$chapterDone = 0
$chapterTotal = 0

$totalDone = 0
$totalTasks = 0

# Baca setiap baris
foreach ($line in $lines) {

    # Deteksi judul BAB
    if ($line -match '^##\s+(BAB\s+[IVX]+.*)$') {

        # Simpan hasil BAB sebelumnya
        if ($null -ne $currentChapter) {

            $percent = 0

            if ($chapterTotal -gt 0) {
                $percent = [math]::Round(
                    ($chapterDone / $chapterTotal) * 100, 1
                )
            }

            $results += [PSCustomObject]@{
                Chapter = $currentChapter
                Done = $chapterDone
                Total = $chapterTotal
                Percent = $percent
            }
        }

        # Mulai BAB baru
        $currentChapter = $Matches[1].Trim()
        $chapterDone = 0
        $chapterTotal = 0

        continue
    }

    # Hitung checklist dalam BAB
    if ($null -ne $currentChapter) {

        if ($line -match '^\s*-\s*\[[xX]\]') {
            $chapterDone++
            $chapterTotal++
        }
        elseif ($line -match '^\s*-\s*\[ \]') {
            $chapterTotal++
        }
    }
}

# Simpan BAB terakhir
if ($null -ne $currentChapter) {

    $percent = 0

    if ($chapterTotal -gt 0) {
        $percent = [math]::Round(
            ($chapterDone / $chapterTotal) * 100, 1
        )
    }

    $results += [PSCustomObject]@{
        Chapter = $currentChapter
        Done = $chapterDone
        Total = $chapterTotal
        Percent = $percent
    }
}

# Hitung keseluruhan
foreach ($item in $results) {
    $totalDone += $item.Done
    $totalTasks += $item.Total
}

$overall = 0

if ($totalTasks -gt 0) {
    $overall = [math]::Round(
        ($totalDone / $totalTasks) * 100, 1
    )
}

# Buat laporan
$report = @(
    "# RINGKASAN PROGRES SKRIPSI"
    ""
    "Terakhir dihitung: $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
    ""
    "## Progres Keseluruhan"
    ""
    "**$overall%** ($totalDone dari $totalTasks tugas selesai)"
    ""
    "## Progres Per Bab"
    ""
    "| Bab | Selesai | Total | Progres |"
    "|---|---:|---:|---:|"
)

foreach ($item in $results) {

    $report += "| $($item.Chapter) | $($item.Done) | $($item.Total) | $($item.Percent)% |"
}

$report += ""
$report += "## Keterangan"
$report += ""
$report += "- Progres dihitung berdasarkan checklist."
$report += "- Perbarui progress-bab.md sebelum menjalankan program."

# Simpan laporan
$report | Set-Content -LiteralPath $output -Encoding UTF8

# Tampilkan hasil
Write-Host ""
Write-Host "PROGRES SKRIPSI BERHASIL DIHITUNG" -ForegroundColor Green
Write-Host "Progres keseluruhan: $overall%"
Write-Host "Tugas selesai: $totalDone dari $totalTasks"

foreach ($item in $results) {
    Write-Host "$($item.Chapter): $($item.Percent)% ($($item.Done)/$($item.Total))"
}

Write-Host ""
Write-Host "Laporan berhasil dibuat: $output" -ForegroundColor Green
