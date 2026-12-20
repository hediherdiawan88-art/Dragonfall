# Dragonfall 0.2.1 — Uji Kontrol

Buka project.godot dengan Godot 4.8 dan tekan F5 setelah impor. Ini revisi dari
Rise of the Dragons 0.2.0; world, bangunan, reruntuhan, dungeon dan aset tetap.

- Pemilihan hero tidak bisa digantikan jurnal. Setelah hero dipilih, jurnal
  memiliki tombol Tutup. Joystick menangkap satu jari hingga lepas, dan tombol
  aksi merespons jari lain. Joystick atau tombol kiri/kanan: dua kontrol terpisah.
- Attack paling besar, tombol aksi melingkar dan minimap punya tombol zoom.
  Zoom juga bisa pakai roda mouse atau +/-; reset tersedia di Pengaturan.
- Panel glass memiliki latar lebih gelap, kontras lebih kuat, dan bisa digulir.
- Menu > Pengaturan > Auto Combat. Default mati. Jika aktif, hero mengejar dan
  menyerang musuh sekitar di luar Sanctuary. Gerakan manual mengambil alih.
  Tidak otomatis membeli barang, memakai potion atau menggunakan return scroll.
- Terrain open world memakai bukit ringan, jalur berkelok, dan warna halus
  sesuai wilayah. Alas bangunan Sanctuary dan tata letak dungeon tidak diubah.

APK Uji Kontrol: Android ARM64, paket id.hedi.dragonfall.controls, terpisah
dari paket Dragonfall 0.2.0. Tidak perlu menghapus versi sebelumnya. Save uji
mulai dari kosong. Jangan memasukkan file penandatanganan ke repositori.

Tes otomatis: `godot --headless --path . -- --smoke-test` dan
`godot --headless --path . --script res://tests/controls.gd`.
Gunakan direktori data terpisah untuk tes karena tes kontrol membuat progres uji.
