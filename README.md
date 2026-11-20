# Urban Harvest Community Mobile

Aplikasi mobile Urban Harvest Community yang dibuat dengan Flutter. Aplikasi ini terhubung ke backend Django REST Framework yang ada di folder `api/`.

## Anggota Kelompok

| Nama | Modul |
| --- | --- |
| Adrian Nathanael Setiawan | Searching LLM |
| Khairani Hanifah Putri | Forum Komunitas |
| Adriana Ainurrahmah Damanik | Marketplace Discovery |
| Vania Apsari Nailah Putri Difa | Autentikasi & Pengguna |
| Muhammad Wisnu Jaya Wardana | Peta Kebun |

## Deskripsi Aplikasi

Urban Harvest Community adalah platform untuk komunitas urban farming. Pengguna bisa jual beli hasil kebun, mencari lokasi kebun di sekitar, berdiskusi di forum, dan mencari produk dengan bantuan AI.

## Daftar Modul

1. **Autentikasi & Pengguna**: login, register, logout, dan profil pengguna.
2. **Marketplace Discovery**: katalog produk, detail produk, keranjang, dan pesanan.
3. **Peta Kebun**: peta lokasi kebun dan pencarian kebun terdekat.
4. **Forum Komunitas**: membuat postingan dan berkomentar.
5. **Searching LLM**: pencarian produk memakai bahasa sehari-hari.

## Peran Pengguna

* **Guest**: melihat katalog, peta, dan forum.
* **Buyer**: membeli produk, memberi ulasan, dan ikut berdiskusi di forum.
* **Seller**: menjual produk dan mengelola pesanan masuk.

## Alur Integrasi dengan Web Service

1. Backend Django menyediakan endpoint JSON menggunakan Django REST Framework.
2. Aplikasi Flutter mengirim request HTTP ke endpoint tersebut.
3. Saat login, backend mengembalikan token yang disimpan di aplikasi dan dikirim lewat header `Authorization: Token <token>` pada request berikutnya.
4. Response JSON diubah menjadi model Dart lalu ditampilkan di aplikasi.

## Struktur Repository

```
api/     backend Django + DRF
mobile/  aplikasi Flutter
```

## Cara Menjalankan

Backend:

```bash
cd api
pip install -r requirements.txt
python manage.py migrate
python manage.py runserver
```

Mobile:

```bash
cd mobile
flutter pub get
flutter run
```

## Tautan

* **Deployment Web:** https://adrian-nathanael-midterm-project.pws.cs.ui.ac.id
* **Desain Figma:** https://www.figma.com/design/uW8pusibGXhxVVTBWcD7JE/Untitled
