# Data

## Bawaan repo: citra sintetis
`data/synthetic/` berisi 6 citra mirip rontgen dada yang dihasilkan kode (`python scripts/make_synthetic.py`).
Bukan data pasien dan bukan data medis. Cukup untuk demo dan CI.

## Memakai X-ray sungguhan (opsional, diunduh sendiri, jangan di-commit)
Letakkan di `data/real/` (sudah di-`.gitignore`), lalu jalankan:

    python src/edge_compare.py --input data/real --output results

Pilihan dataset dengan lisensi yang jelas. **Cek ulang halaman resmi sebelum dipakai**, lisensi bisa berubah:

| Dataset | Lisensi | Catatan |
|---|---|---|
| Chest X-Ray Images (Pneumonia), Kermany dkk. 2018, Mendeley Data v2 | CC BY 4.0 | Rontgen dada anak 1-5 tahun. Wajib mencantumkan atribusi: Kermany, D. S. et al., *Cell* 172(5), 2018. DOI 10.17632/rscbjbr9sj.2 |
| NIH ChestX-ray14 (NIH Clinical Center) | CC0 (domain publik), menurut pengumuman NIH | Sangat besar (~42 GB). Tersedia juga subset sampel di Kaggle. Verifikasi di halaman NIH |
| MedMNIST (ChestMNIST, PneumoniaMNIST) | Tergantung subset, turunan dari dua dataset di atas | Resolusi kecil (28-224 px), mudah diunduh lewat `pip install medmnist` |

Hindari: gambar hasil tangkap layar / unduhan dari Google, artikel jurnal, Radiopaedia, atau situs kasus klinis.
Gambar di sana punya hak cipta masing-masing meski tampak "bebas".
