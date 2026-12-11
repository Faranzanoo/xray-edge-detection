# Kebijakan keamanan

## Cakupan
Proyek ini adalah program baris perintah (CLI) untuk perbandingan deteksi tepi.
Tidak ada server, basis data, akun pengguna, atau layanan online. Dukungan keamanan
hanya untuk versi terbaru di branch `main`.

## Melaporkan kerentanan
Jangan membuka issue publik untuk masalah keamanan. Gunakan fitur pelaporan privat
GitHub: tab **Security** pada repositori ini, lalu **Report a vulnerability**.

## Catatan pemakaian yang aman
- Program membuka berkas gambar lewat OpenCV. Jangan memprosesnya pada gambar dari
  sumber yang tidak Anda percaya.
- Jangan mengunggah citra medis asli, data pasien, atau berkas DICOM ke repositori,
  issue, maupun pull request. Folder `data/real/` sudah diabaikan oleh `.gitignore`.
- Aktifkan hook otomatis setelah clone: `git config core.hooksPath scripts/hooks`. Hook memeriksa setiap commit dan push. Jangan memakai `--no-verify` kecuali Anda yakin.
- Bila kunci atau kredensial terlanjur ter-push: **cabut/ganti dulu di penyedianya**, baru bersihkan riwayat git. Menghapus file saja tidak cukup.
