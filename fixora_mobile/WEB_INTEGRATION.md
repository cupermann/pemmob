# Integrasi website existing (manual; tidak otomatis diubah)

Source `maintenance.zip` menggunakan `maintenance/docker-compose.yml` (MariaDB host 13306), `src/app/Models/User.php`, `src/database/migrations` dan `src/app/Filament/Admin/Resources/PermintaanMaintenanceResource.php`. FastAPI menulis tabel domain yang sama. Filament membaca perubahan ketika refresh; tidak ada push realtime. Nama database aktual dibaca dari environment website, bukan ditebak.

## Database dan roles
- Existing `users.role` dan Spatie pivot `model_has_roles` dengan model type `App\Models\User`; keduanya harus sama. Jika login teknisi gagal 403, cek role dan `teknisis.status='aktif'`. Jangan menambahkan role admin ke mobile.
- `TeknisiResource.php` di ZIP mengisi hidden `user_id` dari email teknisi default (`teknisi@admin.com`). Jika memakai banyak teknisi, ubah resource menjadi pilihan akun teknisi unik yang aktif; satu profile per akun. Jangan memberikan credential shared kepada banyak orang.
- Admin masih `users.id` dan `penugasan_teknisis.admin_id` FK ke `users`. Tidak dipindah ke tabel admins. Ini adaptasi dari pola modul untuk mempertahankan data. Argon2 untuk registrasi mobile, bcrypt Laravel untuk akun existing. Pastikan panel admin tidak mencoba login mahasiswa; jika Laravel harus memverifikasi Argon2, periksa konfigurasi Laravel hasher/rehash compatibility, jangan mengganti algoritme admin sembarangan.

## Verifikasi dan penugasan
Sebelum demo, buka laporan via web dan set status `diverifikasi` dengan `tanggal_verifikasi` melalui aksi/form existing. `assign_teknisi` dalam arsip saat ini visible pada semua status selain ditolak/selesai; untuk memenuhi PRD, batasi `->visible(fn ($record): bool => $record->status === 'diverifikasi')`, tambahkan server-side check terhadap record yang sudah di-refresh dan transaksi DB/lock sebelum assignment. Filter opsi teknisi status aktif. Jangan mengubah tugas setelah `diproses` tanpa workflow penugasan ulang terencana. Existing action `updateOrCreate` dipakai; FastAPI hanya memuat assignment ID terbaru untuk setiap laporan.

## Penutupan laporan
Existing `tutup_laporan` menulis `catatan_admin` dan `tanggal_selesai`, status tetap selesai. FastAPI menampilkan catatan tersebut. Aksi existing dapat diulang, sehingga tambahkan syarat `blank($record->catatan_admin)` dan pemeriksaan ulang server-side (hati-hati: catatan admin lama juga bisa berisi informasi non-penutupan). Untuk jaminan penutupan satu kali yang tepat, gunakan kolom `ditutup_pada` dan `pesan_penutupan` dalam revisi Alembic terpisah dan ubah resource Laravel secara terencana. Tidak termasuk otomatis dalam migrasi awal.

## Storage
Laravel `FileUpload`/`ImageColumn` pada disk `public` (folder `foto-kerusakan` dan `foto-progres`). FastAPI menyimpan file JPEG setelah memvalidasi dan re-encode, path relatif identik. Laravel butuh akses read dari mount sama dan konfigurasi storage link existing. Cek size limits Laravel, PHP/Nginx (web awal 2 MB), mobile API 5 MB. Public disk dapat membuka foto lewat URL tanpa JWT; sebelum deployment, migrasikan foto ke private disk atau buat route media authorized untuk web dan blok direct public URL. Jangan mengklaim seluruh media private hanya karena API terlindungi.

## Pengujian web yang wajib
Jalankan pada DB test terpisah; jangan gunakan `RefreshDatabase` pada DB shared real. Tambah Feature Test Filament: login admin, list menampilkan report created by mobile fixture, verifikasi/assign, monitor foto progress dan penutupan. Uji larangan akses panel oleh mahasiswa, akun teknisi inactive, penugasan salah, repeated closure. Lakukan demo nyata dengan Flutter dan MariaDB yang sama. Installer tidak memodifikasi file PHP Anda dan tidak menjalankan test web.
