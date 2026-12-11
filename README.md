# X-ray Edge Detection: Sobel vs Canny

[![CI](https://github.com/Faranzanoo/xray-edge-detection/actions/workflows/ci.yml/badge.svg)](https://github.com/Faranzanoo/xray-edge-detection/actions/workflows/ci.yml)

Perbandingan dua metode deteksi tepi klasik (Sobel dan Canny) pada citra rontgen dada, dibuat dengan Python dan OpenCV.

![contoh](docs/example_synthetic.png)

*Kiri ke kanan: citra asli, Sobel (ambang Otsu), Canny. Citra di atas adalah **sintetis**, bukan rontgen asli.*

## Apa yang dilakukan
- Membaca semua citra `.png/.jpg/.jpeg` dalam satu folder
- Praproses opsional: Gaussian blur dan CLAHE
- Sobel + ambang Otsu, dan Canny dengan ambang otomatis (berbasis median) atau manual
- Menyimpan panel perbandingan per citra, `metrics.csv`, dan grafik `summary.png`
- Metrik: **kepadatan tepi** (% piksel yang dianggap tepi)

## Hasil pada data sintetis
![ringkasan](docs/summary_synthetic.png)

*Kepadatan tepi per citra. Pada data demo, Sobel (Otsu) menandai jauh lebih banyak piksel sebagai tepi dibanding Canny. Angka ini deskriptif, bukan ukuran akurasi.*

## Cara pakai
Butuh Python 3.11 atau lebih baru.

**Linux / macOS**
```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python scripts/make_synthetic.py                         # membuat data demo
python src/edge_compare.py --input data/synthetic --output results
```

**Windows (Command Prompt / terminal Laragon)**
```bat
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
python scripts\make_synthetic.py
python src\edge_compare.py --input data\synthetic --output results
```

Opsi: `--blur 5` (0-99), `--clahe`, `--canny-low 50 --canny-high 150` (0-255, harus diisi berpasangan), `--show`.
Folder output tidak boleh sama dengan folder input.

Untuk X-ray sungguhan, lihat [`data/README.md`](data/README.md) (dataset berlisensi jelas, diunduh sendiri).

## Struktur proyek
```
xray-edge-detection/
├── src/edge_compare.py        program utama
├── scripts/
│   ├── make_synthetic.py      membuat citra sintetis untuk demo
│   ├── prepush_check.sh       pemeriksaan keamanan sebelum commit/push
│   └── hooks/                 hook git otomatis (pre-commit, pre-push)
├── tests/test_edges.py        pengujian unit
├── data/                      synthetic/ (ikut repo), real/ (tidak ikut repo)
├── docs/                      gambar untuk README
└── .github/                   CI dan Dependabot
```

## Keterbatasan (jujur)
- Ini **deteksi tepi**, bukan segmentasi organ dan bukan diagnosis. Tidak divalidasi secara klinis dan **tidak boleh dipakai untuk keputusan medis**.
- Kepadatan tepi hanya angka deskriptif. Ia tidak mengukur "akurasi" karena tidak ada *ground truth*.
- Hasil sangat bergantung pada praproses dan ambang. Angka antar dataset tidak bisa dibandingkan langsung.
- Citra demo bersifat sintetis dan jauh lebih sederhana dari rontgen sungguhan.
- Program memproses file gambar apa adanya lewat OpenCV. Jangan arahkan ke gambar dari sumber yang tidak Anda percaya.

## Pengujian
```bash
pip install -r requirements-dev.txt
pytest
pip-audit -r requirements.txt     # cek kerentanan dependensi
```

## Keamanan
Proyek ini tidak memakai kunci API atau kredensial apa pun. Agar tetap aman bila kelak ditambahkan, perlindungannya berlapis:

1. **`.gitignore`** memblokir `.env`, kunci privat, berkas kredensial, data nyata, dan hasil olahan. `.env.example` (hanya berisi placeholder) tetap boleh ikut.
2. **Hook git otomatis** memeriksa setiap `git commit` dan `git push`, dan membatalkannya bila ada temuan. Aktifkan sekali setelah clone:
   ```bash
   git config core.hooksPath scripts/hooks
   ```
   Di Linux/macOS jalankan juga `chmod +x scripts/hooks/*`.
3. **CI** (job `scan-kebocoran`) memindai seluruh riwayat commit dengan [gitleaks](https://github.com/gitleaks/gitleaks).
4. **GitHub**: push protection dan pemindaian kebocoran bawaan GitHub.

Pemeriksaan manual: `bash scripts/prepush_check.sh`. Cara melapor masalah keamanan: [SECURITY.md](SECURITY.md).

## Hak cipta dan lisensi
**© 2026 Titan Faranzano. Seluruh hak dilindungi (All rights reserved).**

Kode, dokumentasi, dan citra sintetis di repositori ini dipublikasikan sebagai portofolio.
Tanpa izin tertulis dari pemegang hak cipta, isinya tidak boleh disalin, dimodifikasi, atau
didistribusikan ulang. Rincian lengkap ada di [LICENSE](LICENSE).
Data: lihat [DATA_LICENSES.md](DATA_LICENSES.md). Repositori ini tidak menyertakan citra medis pihak ketiga.

Penulis: Titan Faranzano ([@Faranzanoo](https://github.com/Faranzanoo))
