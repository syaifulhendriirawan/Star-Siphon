# GDD v2: Star-Siphon *(Working Title)* — Prototipe Web (Playgama & CrazyGames)

> **Status Dokumen:** **AKTIF (Source of Truth)**. Menggantikan [gdd-v1.md](file:///c:/Godot/Prototype%20Save%20Planet/Star-Siphon/docs/GDD/gdd-v1.md) *(arsip visi penuh Steam)* untuk pengembangan tahap 1.
> **Istilah Resmi:** Lihat [GLOSSARY.md](file:///c:/Godot/Prototype%20Save%20Planet/Star-Siphon/GLOSSARY.md).
> **Keputusan Arsitektur:** [ADR-0001](file:///c:/Godot/Prototype%20Save%20Planet/Star-Siphon/docs/adr/0001-web-first-multi-portal-release.md) · [ADR-0002](file:///c:/Godot/Prototype%20Save%20Planet/Star-Siphon/docs/adr/0002-layered-25d-with-refined-ai-assets.md) · [ADR-0003](file:///c:/Godot/Prototype%20Save%20Planet/Star-Siphon/docs/adr/0003-earth-quota-split-and-perk-draft.md).
> **Riset Pasar & Kebijakan:** [market-research-steam-itch.md](file:///c:/Godot/Prototype%20Save%20Planet/Star-Siphon/docs/research/market-research-steam-itch.md) · [web-portals-and-ai-policy.md](file:///c:/Godot/Prototype%20Save%20Planet/Star-Siphon/docs/research/web-portals-and-ai-policy.md).

---

## 1. Identitas Proyek & Target Tahap 1

| Atribut | Spesifikasi |
| --- | --- |
| **Judul Sementara (*Working Title*)** | *Star-Siphon* (stasiun: *Aether Relay*) — **wajib ganti nama sebelum daftar Steam/store** karena bentrok SEO (*Yu-Gi-Oh!* & game Android) |
| **Genre** | Sci-Fi Short Active Incremental *(dengan siklus Kuota ala *Bills Must Be Paid*)* |
| **Platform Tahap 1** | Web HTML5: **Playgama** & **CrazyGames** *(opsional pelengkap: itch.io)* |
| **Platform Tahap 2 (Setelah Validasi)** | PC **Steam** (target **\$4,99**, durasi 3–5 jam) — SDK iklan dicopot bersih |
| **Engine & Renderer** | **Godot 4 + GDScript + `Compatibility` (WebGL2)**, ekspor *single-threaded* |
| **Visual** | **Layered 2.5D** (aset 2D tampak berdimensi 3D) + aset AI **yang dirapikan manual** |
| **Durasi Prototipe Web** | **12–15 menit** untuk menamatkan mini Babak 1 (5 **Earth Quota** lunas) + mode lanjut / main ulang |
| **Jadwal Realistis** | **8 minggu** (~7–10 jam/minggu, ramah pemula Godot) |
| **Tagline** | *"Kuras sebuah nebula untuk menghidupkan kembali Bumi—meski dunia yang lahir tak lagi sama."* |

### Empat Pilar Desain
1. **Hook 60 Detik Pertama:** Tembakan **Orbital Strike** perdana, cahaya pertama di Bumi, dan redupnya nebula wajib dirasakan pemain di **Run 1 (detik 45–60)**.
2. **Cozy Tension:** Bahaya meningkatkan keseruan tanpa menghapus **Star Shards** yang sudah dikumpulkan.
3. **Split Decision Nyata:** Pemain membagi **Aether Energy** antara melunasi **Earth Quota** dan memperkuat rig—**tanpa** mini-game judi/koin acak.
4. **Kontras Dua Dunia:** Semakin terang Bumi bermutasi (bioluminesens), semakin redup dan kelam latar nebula.

---

## 2. Core Gameplay Loop & Ekonomi

### A. Mikro-Loop (1 *Siphon Run* = 30–45 Detik)
1. **Terjun ke Nebula (30–45 dtk):** Gerakkan rig mengikuti kursor/sentuhan; laser *auto-fire* menghancurkan kristal bintang dan mengumpulkan **Star Shards**.
2. **Kelola *Siphon Heat* & *Pulsar Wave*:**
   - Menahan **Boost/Overdrive** menaikkan **Siphon Heat** (laser makin kuat & lebar).
   - Jika panas **100%** → **Overheat 2,5 detik** (laser melemah sebentar untuk mendingin).
   - Memencet **Heat Vent / Dash** saat panas tinggi → membuang panas jadi **gelombang kejut** yang memecahkan kristal sekitar!
   - Jika **Shield** habis karena **Pulsar Wave** → rig otomatis *Warp* pulang dengan **100% Star Shards tetap aman** (hanya kehilangan sisa waktu *run*).
3. **Konversi Otomatis di Stasiun:** Semua **Star Shards** langsung berubah menjadi **Aether Energy** *(satu-satunya mata uang belanja; **tanpa** `Credits` atau simbol `$`)*.
4. **Pilih Pembagian (*Split*):**
   - **Tembak Orbital Strike** → menyetor **Aether Energy** untuk mencicil/melunasi **Earth Quota** (mengaktifkan mutasi visual di Bumi!).
   - **Belanja Upgrade Dasar** → memakai **Aether Energy** sisa di panel upgrade ringkas.

### B. Siklus Kuota (*Earth Quota* = 3 *Siphon Run*, ~2 Menit)
- **Tepat waktu (Kuota lunas dalam ≤ 3 *run*):**
  1. Memicu **Orbital Strike** klimaks → **Planet Restoration** naik & **Nebula Depletion** bertambah.
  2. Pemain memilih **1 dari 3 *Mutation Perk*** (mengubah cara main!).
  3. Mendapat **Legacy Points** permanen.
- **Gagal bayar setelah 3 *run* (*Cozy Tension*):**
  1. *Khusus Web (jika platform mendukung):* opsi **1× per siklus** menonton **Rewarded Ad** untuk **+1 *Run* Ekstra**.
  2. Jika tetap gagal → **Blackout**: siklus tagihan diulang dari awal, **100% Legacy Points & riwayat bioma yang pernah terbuka tetap tersimpan** sehingga percobaan berikutnya lebih cepat dan kuat.
- **Akhir Mini Babak 1 (5 *Earth Quota* Lunas, ~12–15 menit):**
  - Momen sinematik kontras: Bumi ~35%–40% menyala bioluminesens melawan nebula yang mulai pucat + 1 kalimat penutup Dr. Nara.
  - Pemain tetap bisa lanjut (**Endless / Mode Ulang dengan Legacy Points**). Tombol menuju halaman Steam **hanya ditampilkan** jika flag portal `isExternalLinksAllowed` bernilai `true`.

---

## 3. Progresi Anti-Bosan (Bukan Pohon *Nodebuster*!)

### A. 9 Upgrade Dasar Ringkas (Menu Bersih Ala [upgrade.png](file:///c:/Godot/Prototype%20Save%20Planet/Star-Siphon/docs/ui-references/upgrade.png))
Tanpa jaring kotak bercabang raksasa — cukup **3 kelompok ringkas** (3 item per kelompok):
- **Mining Rig:** `Laser Power & Width`, `Heat Capacity / Cooling`, `Shield & Magnet Radius`.
- **Station Relay:** `Shard → Aether Ratio`, `Overdrive Multiplier`, `Run Duration (+detik)`.
- **Earth Biosphere:** `Mutation Glow Spread`, `Quota Discount / Efficiency`, `Legacy Resonance Gain` *(dibeli dengan **Legacy Points** permanen)*.

*(Catatan: angka harga & kurva balancing akan diuji saat playtest minggu 3–5.)*

### B. *Mutation Perk* Draft (1 dari 3 Tiap Kuota Lunas)
Hanya memasukkan efek yang **terasa bedanya secara visual & taktis**:
1. **Crystal Forest (*Bioma 1 — Aktif di Web*):** Laser memantul (*ricochet*) ke 1–2+ kristal terdekat.
2. **Ion Aurora (*Bioma 2 — Aktif di Web*):** Pendinginan **Siphon Heat** lebih cepat & pengali *combo* naik tajam.
3. **Shockwave Vent:** Ledakan **Heat Vent** berlipat ganda radius & *damage*-nya.
4. **Overcharge Chain:** Kristal besar meledak berantai ke kristal kecil di sekitarnya.
5. **Magnetic Surge:** Saat **Overdrive** aktif, seluruh **Star Shards** di layar tersedot instan.
6. **Emergency Warp Boost:** Pulang otomatis saat **Shield** habis tetap memberi bonus kecil ke **Aether Energy**.

*(Bioma ke-3 **Neon Ocean / Corrosive DoT**, **Harvester Drones**, bos **Dying Star Core**, dan **30+ Steam Achievements** sengaja **ditunda ke versi Steam**.)*

---

## 4. Kontrol, Layout Responsif & Audio (Ramah Web)

### A. Kontrol "Satu Mouse / Satu Jari"
| Aksi | Desktop (Mouse / KB) | Mobile / Sentuh |
| --- | --- | --- |
| **Gerak & Bidik** | Rig mengikuti kursor (*inertia follow*) | Rig mengikuti geseran jari |
| **Laser Tambang** | **Auto-Fire** saat dekat kristal | **Auto-Fire** |
| **Boost / Overdrive** | Tahan **LMB** | Tombol layar jempol kanan / tahan |
| **Heat Vent / Dash** | **RMB** / `Space` | Tombol layar **Vent** |
| **Orbital Strike** | Tahan tombol **Fire Beam** di HUD | Tahan tombol **Fire Beam** di HUD |

- **Dilarang memakai tombol `Esc`** di versi Web (aturan Playgama `1.5.2`: dipakai browser untuk keluar *fullscreen*).
- Sembunyikan petunjuk tombol keyboard (`LMB/RMB/Space`) saat di mobile, dan sembunyikan tombol sentuh saat di desktop (`device.type`).

### B. Layar Responsif (16:9 ↔ 1:1)
- Wajib rapi tanpa teks terpotong atau menumpuk di layar **landscape 16:9**, **persegi 1:1** (aturan Playgama `1.6.8`), dan **mobile** (ukuran font terbaca min. 11 px pada 800×450).
- Gunakan **Container + Anchor** Godot (`Control`) dengan margin aman; **nebula & planet** mengisi penuh latar (*bleed*), tidak ada *black bars*.

### C. Sinematik 4-Beat Ringkas (Versi WebGL2)
1. **Warp Snap-Back (0,6 dtk):** Zoom cepat dari nebula ke stasiun.
2. **The Vacuum Silence (0,4 dtk):** Partikel tersedot ke meriam + **fade volume musik / mainkan file `.ogg` teredam terpisah** *(jangan gunakan `AudioEffectLowPassFilter` bus di Web — tidak aktif pada mode `Sample` Godot 4.3+!)*.
3. **Orbital Strike (1,2–1,6 dtk):** Berkas plasma raksasa → *flash* 2 frame → *hitstop* singkat → *screen shake* → gelombang mutasi melukis warna neon di Bumi. *(Toggle **Turbo Strike** tersedia setelah tembakan ke-3.)*
4. **Eerie Contrast (2,0 dtk — khusus Kuota Lunas ke-5 / Ending):** Kamera mundur memperlihatkan Bumi bercahaya vs Nebula redup + 1 kalimat Dr. Nara.

---

## 5. Arahan Visual (Layered 2.5D) & Standar Aset AI

- **Layered 2.5D (tanpa mesh 3D berat):**
  - Lapis 1 (belakang, kontras rendah): Nebula gelap bertingkat *parallax* + shader *dithering* halus (mencegah warna belang tanpa HDR di WebGL2).
  - Lapis 2 (tengah, kontras sedang): Stasiun orbit, rig (sprite miring 3–5 frame *banking*), dan Bumi bulat dengan **shader 2D pseudo-sphere + mask bioma** agar berputar & bermutasi halus.
  - Lapis 3 (depan, kontras tinggi): Laser sian/putih, kristal bintang, **Pulsar Wave** oranye-merah, dan percikan bioluminesens hijau/sian/magenta.
- **Standar Wajib Aset AI (Agar Lolos Playgama `4.3.1–4.3.3` & Ringan di RAM):**
  - Gambar konsep di `docs/mockup-ui/` **hanya referensi suasana**, bukan aset final.
  - Semua sprite AI wajib **dirapikan manual**: diperkecil ke resolusi piksel game, kunci palet warna seragam, potong bersih, masukkan ke **sprite atlas ≤ 2048 px**.
  - **UI kustom sci-fi** (tanpa *emoji* sebagai ikon, tanpa template polos).
  - **Dr. Nara:** 1 desain potret konsisten (jangan berubah gaya/usia antar layar!).
  - **Narasi web:** maksimal **1 kalimat pendek (≤ 8–10 kata)** di 4 momen kunci (*mulai, tembakan ke-1, bioma pertama terbuka, akhir Kuota ke-5*), muncul di pojok layar tanpa memblokir kontrol.
- **Audio (Aturan Playgama `3.3.2`):** wajib file **`.ogg`/`.mp3`** asli berlisensi/terekam — **dilarang** suara *beep* sintetis dari kode.

---

## 6. Kepatuhan Portal Web & Arsitektur Adapter

### A. Lapisan Adapter Wajib (Sejak Hari 1)
Pisahkan seluruh logika platform dari kode gameplay inti agar 1 proyek GDScript bersih untuk Playgama, CrazyGames, dan Steam:
- **`SaveAdapter`:**
  - Playgama → **hanya** modul `storage` Bridge (`3.2.1`, dilarang `user://` / `localStorage`).
  - CrazyGames → *Data Module* (`setItem`/`getItem` + toggle *Progress Save* aktif).
  - Steam / Lokal → `user://save.json` (+ *Steam Cloud* nanti).
- **`AdAdapter`:**
  - Playgama → `showInterstitial()` / `showRewarded()`.
  - CrazyGames → SDK v3 midgame / rewarded (`adStarted` pause audio & game!).
  - Steam → *no-op* (seluruh SDK iklan **dicopot** pada export Steam).
- **`PlatformInfo`:** deteksi bahasa (`platform.language`, default Inggris), `device.type` (desktop vs touch), `isExternalLinksAllowed`.

### B. Strategi Iklan & Target KPI
- **0 iklan *midgame* di 3–5 menit pertama.** Setelah itu, serahkan jeda *cooldown* ke SDK portal (jangan buat timer sendiri!).
- **Rewarded Ad sukarela (*opt-in*):**
  1. `2× Aether Energy` pada **Orbital Strike** saat Kuota lunas / hasil besar.
  2. `+1 Run Ekstra` saat gagal melunasi **Earth Quota** (maks. 1× per siklus).
- **Batas Ukuran Target:** usahakan total awal terkompresi **Brotli/Gzip ≤ 20 MB** (agar tembus CrazyGames Mobile Homepage & YouTube Playables ≤ 30 MB!), arsip total ringan, dan RAM mobile **< 300–500 MB**.
- **Target Validasi Go/No-Go ke Steam:** *Average Playtime* ≥ **8–10 menit** di CrazyGames *Basic Launch* + lolos moderasi katalog Playgama. *(Pengungkapan AI wajib jujur di Steam & itch.io jika aset AI masih dipakai di rilis Steam.)*

---

## 7. Roadmap 8 Minggu Ramah Pemula (7–10 Jam/Minggu)

| Minggu | Fokus Utama | Target Selesai ("Bisa Dicoba!") |
| --- | --- | --- |
| **1** | Setup Godot 4 (`GDScript`, `Compatibility`), `SaveAdapter`/`AdAdapter` kosong, & gerak rig 1 jari | Rig meluncur halus mengikuti mouse/sentuhan + laser *auto-fire* ke kotak kristal placeholder |
| **2** | *Siphon Heat*, *Overheat*, *Heat Vent*, *Pulsar Wave*, & **Star Shards** | 1 **Siphon Run** 30–45 detik terasa seru & memuaskan (*juice* dasar: flash, shake, partikel) |
| **3** | Layar stasiun, **Orbital Strike** (2D Bumi berubah warna!), & **Earth Quota** | Di detik 45–60 pemain bisa menembak Bumi → Bumi menyala → nebula meredup! |
| **4** | 9 upgrade ringkas + **Mutation Perk** (*Crystal Forest* & *Ion Aurora*) + **Blackout**/**Legacy** | **Milestone Prototipe Main Penuh** (5 Kuota = 12–15 mnt) bisa ditamatkan dari awal sampai akhir |
| **5** | Aset AI terpoles (*atlas* ≤ 2048 px, 1 potret Dr. Nara, UI kustom non-emoji) & layar 1:1 | Tampilan kohesif, rapi di 16:9 maupun persegi 1:1, bebas *lag* |
| **6** | File audio `.ogg`/`.mp3` asli (BGM + SFX + file `.ogg` teredam untuk Beat 2), aksesibilitas | Game terasa "hidup" dan lolos cek `3.3.2` (tanpa synth beep) |
| **7** | Uji ekspor Web (ukuran Brotli/Gzip, RAM mobile, tanpa `Esc`), pasang SDK Playgama & CrazyGames | Build teruji lokal lewat Playgama QA Tool & siap diunggah |
| **8** | Submit **Playgama Qualification** & **CrazyGames Basic Launch** (+ opsional itch.io demo), catat KPI | Prototipe tayang publik! Pantau *playtime*, retensi, dan umpan balik untuk keputusan menuju Steam |

### Daftar Tunda (*Cut List* — Simpan untuk Versi Steam!)
- Bioma ke-3 (*Neon Ocean* / *DoT*), *Harvester Drones*, bos *Dying Star Core*
- 11–15 bahasa in-game penuh *(versi web cukup Inggris dulu!)*
- 30+ *Steam Achievements* & lencana *Steam Deck Verified*
- Arsip panjang dialog Dr. Nara & komisi ulang *key art* (pakai modal web bila terkumpul!)
- Rebranding final sebelum daftar *Steam Direct* (\$100)
