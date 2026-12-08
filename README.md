# checkaq

A new Flutter project.

## Getting Started

# CheckAQ — Aplikasi Mobile Pemantau Kualitas Udara (OpenAQ)

Aplikasi mobile **Flutter/Dart** untuk memantau kondisi kualitas udara di **38 ibu kota provinsi di Indonesia** menggunakan data sensor dari **OpenAQ API v3**, lengkap dengan klasifikasi 5 tingkat kualitas udara, rekomendasi *precaution*, efek *glassmorphism*, animasi *tap* & *hold*, serta pencarian kota secara *real-time*.

---

## Identitas Pembuat

* **Nama:** Reinheart Silalong Alinan
* **NIM:** D121241064
* **Program Studi:** Teknik Informatika
* **Fakultas:** Fakultas Teknik
* **Universitas:** Universitas Hasanuddin

---

## Fitur Utama

* **Cakupan 38 Ibu Kota Provinsi:** Memuat daftar ibu kota provinsi di Indonesia beserta koordinat wilayahnya.
* **Pencarian Kota (*Search Bar*):** Memfilter daftar kota berdasarkan nama kota atau provinsi secara langsung.
* **Tampilan Grid 2 Kolom & Glassmorphism:** Kartu kota bergaya *frosted glass* di atas latar gradasi biru langit muda dengan pewarnaan kategori otomatis.
* **5 Kategori Kualitas Udara & Precaution:** Mengelompokkan kondisi udara berdasarkan konsentrasi **PM2.5** (`µg/m³`) beserta saran tindakan singkat.
* **Interaksi *Tap* & *Hold*:**
  * **Tap singkat:** Membuka *pop-up* detail berisi nama kota/provinsi, nama stasiun, nilai polutan (`PM`), klasifikasi, rekomendasi *precaution*, dan waktu lokal.
  * **Hold (tekan & tahan):** Memudarkan transparansi kartu secara halus hingga jari dilepas.

---

## Klasifikasi Kualitas Udara (Acuan PM2.5)

| Kategori | Rentang PM2.5 (`µg/m³`) | Warna Kartu | Rekomendasi Singkat (*Precaution*) |
| :--- | :--- | :--- | :--- |
| **Baik** | `0 – 15.0` | Hijau muda | Udara bersih dan aman. Bebas beraktivitas di luar ruangan. |
| **Cukup Aman / Sedang** | `15.1 – 35.0` | Hijau kekuningan / Kuning | Cukup aman; kelompok sensitif sebaiknya mengurangi aktivitas berat di luar. |
| **Tidak Sehat (Kelompok Sensitif)** | `35.1 – 55.0` | Kuning / Oranye | Gunakan masker saat di luar ruangan dan kurangi durasi olahraga *outdoor*. |
| **Tidak Sehat** | `55.1 – 150.0` | Oranye / Merah | Batasi aktivitas luar ruangan, tutup ventilasi, dan gunakan masker (KN95/N95). |
| **Berbahaya** | `> 150.0` | Merah tua | Hindari aktivitas luar ruangan sepenuhnya dan gunakan *air purifier* di dalam. |

---

## Prasyarat & Konfigurasi API Key

1. **Flutter SDK** sudah terpasang dan terkonfigurasi (`flutter doctor` berjalan tanpa kendala).
2. **Akun & API Key OpenAQ v3:**
   * Daftar di [OpenAQ](https://openaq.org/) dan buat **API Key** pada halaman pengaturan akun.
   * Masukkan API Key Anda pada *service* pemanggil API (`OpenAqService`) melalui *header* `X-API-Key`.

---

## Cara Menjalankan Aplikasi

1. **Masuk ke direktori proyek:**
   ```bash
   cd checkaq