# ==========================================
# ACADEMIC FOUNDATION VALIDATOR - MUFRADAPLAY
# ==========================================

$ErrorActionPreference = "Stop"

# Lokasi repository
$root = Split-Path $PSScriptRoot -Parent

$jsonPath = Join-Path $root "00-administrasi\konfigurasi\identitas.json"
$identityPath = Join-Path $root "00-administrasi\identitas-penelitian.md"
$reportPath = Join-Path $PSScriptRoot "foundation-report.md"

$issues = @()
$passed = @()

# Fungsi pemeriksaan file
function Test-RequiredFile {
    param([string]$Path)

    if (Test-Path -LiteralPath $Path -PathType Leaf) {
        $script:passed += "File tersedia: $Path"
        return $true
    }

    $script:issues += "File tidak ditemukan: $Path"
    return $false
}

# 1. Pemeriksaan dokumen
$jsonExists = Test-RequiredFile $jsonPath
$identityExists = Test-RequiredFile $identityPath

$requiredFiles = @(
    "00-administrasi\README.md",
    "00-administrasi\catatan-konsultasi.md",
    "00-administrasi\pedoman\metadata-pedoman.md",
    "00-administrasi\pedoman\keputusan-format.md",
    "00-administrasi\pembimbing\data-pembimbing.md",
    "00-administrasi\keputusan\log-keputusan.md"
)

foreach ($file in $requiredFiles) {
    Test-RequiredFile (Join-Path $root $file) | Out-Null
}

# 2. Validasi JSON
$data = $null

if ($jsonExists) {
    try {
        $rawJson = Get-Content -LiteralPath $jsonPath -Raw -Encoding UTF8
        $data = $rawJson | ConvertFrom-Json
        $passed += "Format JSON valid."
    }
    catch {
        $issues += "JSON tidak valid: $($_.Exception.Message)"
    }
}

# 3. Pemeriksaan data wajib
if ($null -ne $data) {

    $requiredValues = @{
        "Nama proyek" = $data.project.name
        "Judul penelitian" = $data.research.title
        "Bidang penelitian" = $data.research.field
        "Nama produk" = $data.research.product
        "Sasaran penelitian" = $data.research.target
        "Metode penelitian" = $data.research.method
        "Model pengembangan" = $data.research.development_model
        "Bahasa kerja" = $data.research.working_language
    }

    foreach ($item in $requiredValues.GetEnumerator()) {
        if ([string]::IsNullOrWhiteSpace([string]$item.Value)) {
            $issues += "Data wajib kosong: $($item.Key)"
        }
        else {
            $passed += "Data tersedia: $($item.Key)"
        }
    }

    # 4. Pemeriksaan status konfirmasi
    foreach ($item in $data.confirmation.PSObject.Properties) {
        if ($item.Value -eq "PENDING") {
            $issues += "Menunggu konfirmasi: $($item.Name)"
        }
        elseif ($item.Value -eq "CONFIRMED") {
            $passed += "Terkonfirmasi: $($item.Name)"
        }
        else {
            $issues += "Status belum dikenali: $($item.Name)"
        }
    }

    # 5. Pemeriksaan konsistensi Markdown
    if ($identityExists) {
        $markdown = Get-Content -LiteralPath $identityPath -Raw -Encoding UTF8

        if ($markdown.Contains([string]$data.research.title)) {
            $passed += "Judul penelitian konsisten dengan JSON."
        }
        else {
            $issues += "Judul penelitian berbeda atau belum tersedia di Markdown."
        }

        if ($markdown.Contains([string]$data.project.name)) {
            $passed += "Nama proyek konsisten dengan JSON."
        }
        else {
            $issues += "Nama proyek berbeda atau belum tersedia di Markdown."
        }
    }

    # 6. Jumlah siswa
    if ($null -eq $data.participants.students.count) {
        $issues += "Jumlah siswa belum ditentukan."
    }

    # 7. Bahasa akhir
    if ([string]::IsNullOrWhiteSpace([string]$data.research.final_language)) {
        $issues += "Bahasa naskah akhir belum ditentukan."
    }
}

# 8. Penyusunan laporan
$report = @(
    "# Laporan Academic Foundation"
    ""
    "Waktu pemeriksaan: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
    ""
    "## Ringkasan"
    ""
    "- Pemeriksaan berhasil: $($passed.Count)"
    "- Perlu ditindaklanjuti: $($issues.Count)"
    ""
    "## Pemeriksaan Berhasil"
    ""
)

foreach ($item in $passed) {
    $report += "- [x] $item"
}

if ($passed.Count -eq 0) {
    $report += "- Belum ada pemeriksaan berhasil."
}

$report += ""
$report += "## Perlu Ditindaklanjuti"
$report += ""

foreach ($item in $issues) {
    $report += "- [ ] $item"
}

if ($issues.Count -eq 0) {
    $report += "- Tidak ada temuan."
}

$report += ""
$report += "## Keterangan"
$report += ""
$report += "Laporan ini memeriksa kelengkapan administratif dan teknis."
$report += "Laporan bukan penilaian kelayakan akademik penelitian."

$report | Set-Content -LiteralPath $reportPath -Encoding UTF8

# 9. Tampilan terminal
Write-Host ""
Write-Host "ACADEMIC FOUNDATION VALIDATOR" -ForegroundColor Cyan
Write-Host "Pemeriksaan berhasil : $($passed.Count)" -ForegroundColor Green
Write-Host "Perlu ditindaklanjuti: $($issues.Count)" -ForegroundColor Yellow
Write-Host "Laporan: $reportPath"
