# Game Design Document: Star-Siphon (Working Title)

> [!NOTE]
> **Status: Arsip Visi Penuh (Steam).** Untuk pengembangan aktif tahap 1 (prototipe web **Playgama & CrazyGames**), gunakan [gdd-v2-web-prototype.md](file:///c:/Godot/Prototype%20Save%20Planet/Star-Siphon/docs/GDD/gdd-v2-web-prototype.md) sebagai acuan utama. Beberapa keputusan di dokumen ini (mesh 3D hybrid, 3 mata uang, pohon upgrade besar, 11–15 bahasa awal, timeline 4 bulan) telah diubah — lihat `GLOSSARY.md` dan `docs/adr/`.

## 1. Ringkasan Eksekutif & Identitas Game

| Atribut | Spesifikasi |
| --- | --- |
| **Judul (Working Title)** | *Star-Siphon* |
| **Genre** | Sci-Fi Short Active Incremental |
| **Platform Target** | PC (Steam — *Mouse-Only*, *Mouse + Keyboard*, *Controller / Steam Deck Ready*) |
| **Estimasi Durasi** | 3–5 Jam (Kampanye Utama) + Mode *Endless Overdrive* |
| **Target Harga Rilis** | $4,99 (opsi $5,99–$6,99 jika konten & polesan akhir sangat padat) |
| **Target Waktu Produksi** | 3–5 Bulan (tim mikro / *solo dev*) |
| **Tagline** | *"Kuras sebuah nebula untuk menghidupkan kembali Bumi—meski dunia yang lahir tak lagi sama."* |

### Empat Pilar Desain (*Design Pillars*)

1. **Active Risk-Reward Mining:** *Run* singkat berdurasi 30–60 detik yang cepat dan ramah *mouse-only*, di mana mendorong batas panas (*Siphon Heat*) memperbesar hasil sekaligus mengundang bahaya.
2. **Visceral Orbital Payoff:** Stasiun *Aether Relay* bukan sekadar menu *upgrade* pasif; menembakkan *Orbital Plasma Beam* ke Bumi adalah aksi utama kedua dengan sensasi hantaman yang berat dan memuaskan.
3. **Symbiotic Two-World Contrast:** Transformasi visual dua arah—Bumi yang mati berubah menjadi ekosistem bioluminesens bercahaya sambil memberi *buff* strategis (*buildcrafting*), sementara latar Nebula Aether perlahan meredup hingga gelap total.
4. **Bite-Sized Ecological Irony:** Narasi ringkas melalui transmisi radio Dr. Nara langsung di antarmuka tanpa jeda *cutscene* panjang, membangun ketegangan emosional di balik pertumbuhan angka progresi.

---

## 2. Core Gameplay Loop

### A. Mikro-Loop (Satu Siklus ~60–90 Detik)

1. **Terjun ke Nebula (30–60 detik):** Pemain mengendalikan rig penambangan di Nebula Aether untuk memecah kristal bintang (*Star Shards*) dengan laser aktif.
2. **Kelola Risiko (*Siphon Heat*):** Menahan *Boost/Overdrive* menaikkan *Siphon Heat*—memperlebar sinar laser dan memperbesar daya sedot magnet, tetapi memicu ancaman lebih agresif (*Pulsar Wave*, radiasi, pusaran gravitasi).
3. **Warp Retreat (<1 detik):** Saat waktu *run* habis, *hull* kritis, atau pemain menarik diri secara manual, rig melesat kembali ke stasiun orbit *Aether Relay*.
4. **Refine & Orbital Strike (5–10 detik):** *Star Shards* diproses otomatis di cincin reaktor hingga kapasitor mencapai *Overcharge*. Pemain memilih sektor target di permukaan Bumi, menahan tombol untuk memompa *multiplier*, lalu menembakkan pilar plasma raksasa ke planet.
5. **Upgrade & Redeploy (10–20 detik):** Tembakan plasma memutasi biosfer Bumi serta menghasilkan *Credits* / poin progresi. Pemain membeli 2–4 *upgrade* cepat di *Upgrade Hub*, lalu langsung terjun ke *run* berikutnya.



### B. Sistem Umpan Balik Dua Arah (*Symbiotic Buildcrafting*)

Agar Bumi tidak sekadar menjadi "piala visual" pasif, sektor permukaan Bumi yang ditembak *Orbital Plasma Beam* membentuk bioma bioluminesens berbeda yang langsung memodifikasi gaya main rig di *run* berikutnya:

| Sektor Target Bumi | Bioma Bioluminesens | Efek Buildcrafting di Nebula |
| --- | --- | --- |
| **Daratan / Pegunungan** | *Crystal Spore Forest* | Laser memantul (*ricochet / Aether Tether*) antar kristal berdekatan seperti pinball |
| **Palung / Samudra Kering** | *Neon Spore Ocean* | Menambahkan efek korosi area (*DoT*) yang melunakkan gugus kristal padat |
| **Atmosfer / Kutub** | *Ion Aurora* | Mempercepat pendinginan *Siphon Heat*, memperluas *Tractor Field*, dan menaikkan *Overcharge Multiplier* |

---

## 3. Pacing 3–5 Jam & Struktur Progresi

Untuk mencegah kejenuhan di *mid-to-endgame*, game tidak hanya menaikkan HP kristal dan biaya *upgrade*, melainkan menerapkan **perubahan aturan main (*rule-shift*) setiap 45–60 menit**:

| Babak | Estimasi Waktu | Zona Nebula & Bahaya Baru | Perubahan Mekanik (*Rule-Shift*) | Kondisi Dua Dunia |
| --- | --- | --- | --- | --- |
| **Babak 1: Ignition** *(Cakupan Demo 20–30 mnt)* | 0:00 – 1:00 | *Outer Aether*: Kristal standar & *Pulsar Wave* linier | Laser fokus, kombo rantai ledakan dasar, tembakan plasma perdana | Nebula terang penuh warna; Bumi mulai memunculkan retakan bercahaya pertama |
| **Babak 2: Mutation** | 1:00 – 2:15 | *Radiation Belt*: Gugus kristal keras & pusaran gravitasi (*gravity vortex*) | Terbuka pemilihan 3 bioma Bumi (*buildcrafting*), *Aether Tether*, dan *buff* badai aurora | Nebula mulai sedikit memudar; 30%–50% permukaan Bumi berubah neon hijau-magenta |
| **Babak 3: Depletion** | 2:15 – 3:30 | *Fading Rift*: Anomali *Void Rift* & pulsar berpola ganda | **Otomasi Aktif:** *Harvester Drones* hadir, namun kecepatannya melonjak 3× hanya saat disapu laser pemain (tetap aktif, bukan *idle* pasif) | Nebula tampak pucat & tercabik; Bumi makin menyala terang, Dr. Nara mulai ragu |
| **Babak 4: The Dying Core** | 3:30 – 4:30 | *Core Abyss*: Inti bintang sekarat (*Dying Star Core*) berfase serangan | Pertarungan pengurasan inti berbatas waktu + tembakan *Overcharge* final | Bumi ~98%–100% *Reborn*; Nebula ~98%–100% *Exhausted* (gelap total) |
| **Post-Game** | 4:30+ | *Endless Overdrive Mode* | Pengali skor tanpa batas, tantangan *run*, *Turbo Strike*, dan 30+ *Steam Achievements* | Mode arsip & *replayability* berbiaya produksi rendah

 |

### Pohon Upgrade 3 Cabang (*Upgrade Hub*)

* **Mining Rig:** Kekuatan & lebar laser, batas aman *Siphon Heat*, kapasitas *Shield/Hull*, radius *Tractor Field*, *cooldown Dash/Heat Vent*, serta *Harvester Drones*.
* **Station Relay:** Rasio konversi *Shards → Energy*, batas atas *Overcharge Multiplier*, kapasitas kapasitor, kecepatan transisi *Warp*, dan fitur *Turbo Strike*.
* **Earth Biosphere:** Radius sebaran mutasi bioluminesens per tembakan, penguatan sinergi 3 bioma, pembukaan sektor target baru, serta pemulihan data telemetri Dr. Nara.



---

## 4. Kontrol, Kamera & Sinematik In-Engine

### A. Skema Kontrol (Ramah *Mouse-Only*, Anti Pegal Klik)

Kontrol utama tidak mewajibkan *joystick* agar pemain nyaman menyelesaikan sesi 3–5 jam dengan satu tangan, namun tetap mendukung *twin-stick* dan *Steam Deck*:

| Aksi | Mouse-Only (Default) | Hybrid (Mouse + KB) | Controller / Steam Deck |
| --- | --- | --- | --- |
| **Gerak & Bidik Rig** | *Inertia follow* lembut mengikuti kursor (`0,12–0,18 dtk` *damping*) + *banking sprite* 3–5 frame | `WASD` gerak rig, mouse membidik | Analog Kiri gerak + *auto-aim* (Analog Kanan bidik manual) |
| **Laser Tambang** | **Auto-Fire** saat menyapu kristal + *magnetic aim-assist* 8°–12° | Auto-Fire / tahan LMB | Auto-Fire |
| **Boost / Overdrive** | Tahan **Klik Kiri (LMB)** | Tahan **LMB** atau `1` | Tahan **RT / R2** |
| **Dash / Heat Vent** | **Klik Kanan (RMB)** | **RMB** atau `3` | **LT / L2** atau **A** |
| **Warp / Discharge** | Klik HUD / **Middle Click** | `SPACE` (Warp) / `ENTER` (Discharge) | **B** (Warp) / Tahan **X** (Discharge)

 |

### B. Desain Kamera

* **Nebula Run (*Dynamic Look-Ahead Framing*):** Rig ditempatkan *offset* 15%–20% ke sisi belakang arah bidik (bukan terkunci di tengah layar) agar ruang depan cukup luas untuk membaca gelombang bahaya. Sudut 2.5D miring 20°–25° dengan 3 lapis *parallax* (`0,15×` latar nebula, `0,45×` kristal jauh, `1,0×` bidang aksi). Zoom melebar dinamis dari `1,0×` ke `0,88×–0,92×` saat *Overcharge* aktif.


* **Orbital View (*Heroic Wide-Framing*):** Stasiun *Aether Relay* ditempatkan di kiri atas dan lengkungan horizon Bumi di kanan bawah untuk membentuk garis baca diagonal alami saat berkas plasma ditembakkan.



### C. Sinematik 4-Beat Loop (100% In-Engine, Tanpa Layar Loading)

1. **Beat 1 — *Warp Snap-Back* (0,6 dtk):** *Whip-zoom out* cepat; rig berubah menjadi garis cahaya biru-jingga menuju cincin reaktor stasiun.
2. **Beat 2 — *The Vacuum Silence* (0,4 dtk):** *Dolly-in* halus ke inti reaktor, seluruh partikel tersedot ke moncong meriam, layar sedikit menggelap (*vignette*), dan audio latar dipotong sementara dengan *low-pass filter*.
3. **Beat 3 — *The Orbital Strike* (1,6–1,8 dtk):** Kamera mengikuti pilar plasma ke kerak Bumi. Tepat saat tumbukan: *impact flash* putih 2 *frame*, *hitstop* 60 ms, hentakan *sub-bass*, dan gelombang kejut melingkar yang melukis bioma bioluminesens secara *real-time*. *(Setelah tembakan ke-5, tersedia toggle **Turbo Strike** yang memadatkan Beat 2–3 menjadi 0,8 dtk).*
4. **Beat 4 — *The Eerie Contrast* (3,0 dtk — khusus Milestone & Ending):** *Slow orbital pull-back* membingkai Bumi yang bercahaya penuh kontras melawan Nebula Aether yang gelap habis, diikuti transmisi singkat Dr. Nara.



---

## 5. Arahan Visual (2.5D Pixel Art) & Audio/Juice

### A. Pipeline 2.5D Pixel Art (Ramping untuk Solo Dev)

* **Hybrid Rendering:** Gunakan model 3D *low-poly* sederhana dengan *pixelation shader* + *palette quantization* untuk Bumi (agar rotasi lengkung & mutasi permukaan mulus) serta stasiun *Aether Relay*; gunakan sprite 2D ber-*normal map* dan *sprite stacking/banking* untuk rig dan kristal.
* **Disiplin Teknis:** Kunci satu resolusi piksel virtual dan aktifkan *pixel-snapping* ketat pada pergerakan kamera serta efek *shake* untuk menghindari *mixels* dan *pixel shimmering*.

### B. Aturan Hierarki Kontras 3 Lapis (Anti Kelelahan Mata)

1. **Lapis Latar (Kontras Rendah):** Nebula Aether bernuansa gelap/dingin (ungu tua, nila, hingga hitam hampa seiring deplesi).
2. **Lapis Menengah (Kontras Sedang):** Rig penambangan, stasiun orbit, dan daratan mati Bumi (abu metalik, cokelat abu, aksen jingga industri).
3. **Lapis Aksi & Imbalan (Kontras Tertinggi):** Laser sian/putih, kristal bintang, indikator bahaya merah-oranye (*Pulsar Wave*), dan ekosistem bioluminesens Bumi (hijau neon, sian, magenta).



### C. Resep *Feel, Juice* & Aksesibilitas

* **Kontak Tambang:** *Hitstop* 20–40 ms saat kristal besar pecah; *directional micro-shake* 80–120 ms berlawanan arah laser; audio *pitch-scaling* (*chime* kaca + dengung energi yang nadanya terus naik tiap *shard* tersedot beruntun).
* **Opsi Aksesibilitas Wajib:** *Slider* intensitas *screen shake* (0%–100%), *toggle* pengurangan *bloom/flash*, mode kontras ramah buta warna untuk bahaya pulsar, dan tombol *Turbo Strike*.

---

## 6. Narasi Ringkas & Daftar Karakter

* **Format Penyampaian:** *Radio micro-logs* (potret pixel + 1–2 kalimat singkat) muncul di sudut kiri bawah HUD tanpa menghentikan aksi, serta dapat dibaca ulang di menu *Archive*.


* **Tokoh Utama:**
* **Pilot (Pemain):** Operator tunggal Proyek *Star-Siphon* (protagonis bisu agar imersi langsung terjaga).
* **Dr. Nara:** Kepala ilmuwan biosfer di *Aether Relay*. Busur emosinya bergeser dari optimistis dan teknis (Babak 1), terpukau oleh mutasi neon (Babak 2), mulai gelisah melihat ekosistem tak lagi ramah bagi manusia (Babak 3), hingga kontemplatif di akhir (*"Apakah kita menyelamatkan dunia kita, atau mengulang siklus yang sama?"*).





---

## 7. Fitur Indeks, Milestone Produksi & Strategi Rilis

### Feature Index & Status Awal

| Kode | Fitur | Prioritas | Status |
| --- | --- | --- | --- |
| `F-01` | Kontrol Rig *Mouse-Only* (*Inertia Follow*, *Auto-Fire*, *Overdrive*, *Dash Vent*) | P0 (Core) | Konsep |
| `F-02` | Arena Nebula 2.5D, Kristal Bintang, *Siphon Heat* & *Pulsar Wave* | P0 (Core) | Konsep |
| `F-03` | Transisi *Warp*, Reaktor *Aether Relay* & *Orbital Plasma Strike* (4-Beat) | P0 (Core) | Konsep |
| `F-04` | *Shader* Transformasi Bumi (3 Bioma) & Deplesi Latar Nebula | P0 (Core) | Konsep |
| `F-05` | Sistem *Symbiotic Buildcrafting* & *3-Branch Upgrade Hub* | P1 (Loop) | Konsep |
| `F-06` | *Rule-Shift* Babak 2–4 (*Aether Tether*, *Active Drones*, *Dying Star Core*) | P1 (Content) | Konsep |
| `F-07` | *Radio Micro-Logs* Dr. Nara & Lokalisasi Multi-Bahasa | P1 (Polish) | Konsep |
| `F-08` | Mode *Endless Overdrive*, *Turbo Strike*, *Steam Achievements* & Dukungan *Controller* | P2 (Launch) | Konsep |

### Roadmap Produksi 4 Bulan (Target Ramping)

1. **Minggu 1–3 (*Look-Dev & Vertical Slice*):** Kunci *pipeline* 2.5D pixel bebas *mixels*, buat prototipe *loop* 60 detik (`F-01`–`F-04`), dan uji klip 10–15 detik di media sosial / komunitas pemain untuk memvalidasi daya tarik visual.
2. **Minggu 4–7 (*Demo Build — Babak 1*):** Bangun konten demo 20–30 menit (hingga 1–2 transformasi awal Bumi), buka halaman Steam, dan kumpulkan *playtest* untuk mengukur retensi serta rasio waktu aksi vs. menu.
3. **Minggu 8–13 (*Full Campaign — Babak 2–4*):** Produksi penuh 3 bioma *buildcrafting*, bahaya zona baru, *Active Drones*, klimaks *Dying Star Core*, dan penyeimbangan ekonomi 3–5 jam.
4. **Minggu 14–16 (*Polish, Next Fest & Launch*):** Lokalisasi teks singkat ke 11–15+ bahasa utama Steam (termasuk Mandarin Sederhana, Jepang, Jerman, Rusia, Portugis Brasil), verifikasi Steam Deck, ikuti Steam Next Fest (usahakan setelah melampaui 3.000–5.000 *wishlist*), lalu rilis penuh dengan target 10.000+ *wishlist*.

Jika GDD ini sudah sesuai, bagian mana yang ingin Anda pecah menjadi dokumen teknis lebih rinci terlebih dahulu—misalnya **tabel formula ekonomi & node upgrade 3 cabang**, **spesifikasi *shader* & *scene tree* Godot**, atau **naskah lengkap *micro-logs* Dr. Nara per babak**?