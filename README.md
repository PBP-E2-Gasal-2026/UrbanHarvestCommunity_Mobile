<p align="center">
  <img src="docs/logo.png" width="120" alt="Urban Harvest Community">
</p>

# Urban Harvest Community Mobile

Aplikasi mobile Urban Harvest Community yang dibuat dengan Flutter. Aplikasi ini terhubung ke backend Django REST Framework yang ada di folder `api/`, yaitu backend yang sama dengan situs web Proyek Tengah Semester.

## Anggota Kelompok E2

| Nama | NPM | Modul |
| --- | --- | --- |
| Adrian Nathanael Setiawan | 2506591053 | Searching LLM |
| Khairani Hanifah Putri | 2506587371 | Forum Komunitas |
| Adriana Ainurrahmah Damanik | 2506656375 | Marketplace Discovery, Video Promosi |
| Vania Apsari Nailah Putri Difa | 2506615103 | Autentikasi & Pengguna |
| Muhammad Wisnu Jaya Wardana | 2506615236 | Peta Kebun |

## Deskripsi Aplikasi

**Urban Harvest Community** adalah aplikasi untuk komunitas urban farming. Lewat aplikasi ini, warga kota bisa menjual dan membeli hasil kebun dari tetangga sekitar, menemukan lokasi kebun komunitas di peta, berbagi pengalaman di forum, dan mencari produk memakai bahasa sehari-hari dengan bantuan AI.

Tujuannya supaya hasil kebun urban lebih mudah sampai ke pembeli terdekat tanpa perantara, dan supaya sesama pegiat urban farming bisa saling terhubung.

## Daftar Modul dan Pembagian Kerja

| Modul | Penanggung Jawab | Fitur |
| --- | --- | --- |
| Autentikasi & Pengguna | Vania Apsari Nailah Putri Difa | Login, register, logout, profil pengguna, pengajuan menjadi penjual, profil toko (merchant) |
| Marketplace Discovery | Adriana Ainurrahmah Damanik | Katalog dengan pencarian, filter kategori/harga/lokasi, peta produk, detail produk, ulasan, halaman toko penjual, keranjang, checkout, pesanan, penjualan, kelola produk (tambah/edit/arsip/hapus, upload foto, titik pengambilan di peta) |
| Video Promosi | Adriana Ainurrahmah Damanik | Video promosi aplikasi mobile dan situs web ([tonton](https://adrian-nathanael-midterm-project.pws.cs.ui.ac.id/#video-promosi)) |
| Peta Kebun | Muhammad Wisnu Jaya Wardana | Peta lokasi kebun, pencarian kebun terdekat, kelola lokasi kebun milik sendiri |
| Forum Komunitas | Khairani Hanifah Putri | Membuat, mengedit, dan menghapus postingan, komentar, like |
| Searching LLM | Adrian Nathanael Setiawan | Pencarian produk dengan bahasa sehari-hari memakai LLM |

## Peran Pengguna

| Peran | Yang bisa dilakukan |
| --- | --- |
| **Guest** (belum login) | Melihat katalog dan detail produk, melihat peta kebun, membaca forum |
| **Farmer** (pengguna terdaftar) | Semua fitur guest, ditambah keranjang, checkout, melihat pesanan, memberi ulasan, menulis postingan dan komentar, menambahkan lokasi kebun, mengajukan diri menjadi penjual |
| **Farmer-Seller** (penjual) | Semua fitur farmer, ditambah mengelola produk dan memproses pesanan masuk |
| **Admin** | Meninjau pengajuan penjual dan mengelola data lewat Django admin |

## Alur Integrasi dengan Web Service

Aplikasi mobile dan situs web memakai backend dan database yang sama, jadi data yang dibuat di web langsung muncul di aplikasi dan sebaliknya. Backend Django Proyek Tengah Semester ditambah endpoint JSON memakai Django REST Framework di setiap modul.

1. **Login.** Aplikasi mengirim `POST /auth/api/login/` berisi username dan password. Backend mengembalikan token, lalu token disimpan di `SharedPreferences`.
2. **Request berikutnya.** Setiap request dari aplikasi mengirim header `Authorization: Token <token>`, sehingga backend tahu siapa penggunanya dan apa perannya.
3. **Ambil data.** Aplikasi memanggil endpoint memakai package `http`, misalnya `GET /marketplace/api/search/?q=tomat&page=1`.
4. **Ubah ke model Dart.** Response JSON di-*parse* menjadi model Dart (misalnya `Product.fromJson`) lalu ditampilkan di widget.
5. **Kirim data.** Form di aplikasi dikirim sebagai JSON atau `multipart/form-data` (untuk upload foto). Backend memvalidasi data memakai Django Form yang sama dengan versi web, jadi aturan validasinya sama persis.
6. **Error.** Backend mengembalikan status code dan pesan error dalam JSON, lalu aplikasi menampilkannya ke pengguna.

Endpoint utama per modul:

| Modul | Endpoint |
| --- | --- |
| Autentikasi | `/auth/api/login/`, `/auth/api/register/`, `/auth/api/logout/`, `/auth/api/profile/`, `/auth/api/seller/apply/`, `/auth/api/merchant/` |
| Marketplace | `/marketplace/api/search/`, `/marketplace/api/products/<id>/`, `/marketplace/api/sellers/<username>/`, `/marketplace/api/cart/`, `/marketplace/api/checkout/`, `/marketplace/api/orders/`, `/marketplace/api/my-products/` |
| Peta Kebun | `/map/api/locations/`, `/map/api/nearby/`, `/map/api/mine/`, `/map/api/locations/<id>/` |
| Forum | `/forum/api/posts/`, `/forum/api/posts/<id>/comments/`, `/forum/api/posts/<id>/like/` |
| Searching LLM | `/llm-search/api/jobs/`, `/llm-search/api/jobs/<id>/` |

## Struktur Repository

```
api/     backend Django + DRF (dipakai web dan mobile)
mobile/  aplikasi Flutter
docs/    logo
```

## Cara Menjalankan

Backend:

```bash
cd api
pip install -r requirements.txt
python manage.py migrate
python manage.py seed_marketplace
python manage.py seed_map
python manage.py runserver
```

Mobile (bawaan memakai API di deployment PWS):

```bash
cd mobile
flutter pub get
flutter run
```

Untuk memakai backend lokal dari emulator Android:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

## Tautan

* **Deployment Web:** https://adrian-nathanael-midterm-project.pws.cs.ui.ac.id
* **Desain Figma:** https://www.figma.com/design/uW8pusibGXhxVVTBWcD7JE/Untitled
* **APK:** menyusul setelah Checkpoint 1
* **Video Promosi (web & mobile):** https://adrian-nathanael-midterm-project.pws.cs.ui.ac.id/#video-promosi
