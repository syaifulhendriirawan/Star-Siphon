# Riset Portal Web, Kebijakan AI & Kendala Ekspor Web Godot 4: Star-Siphon

**Tanggal Riset:** 30 Desember 2026
**Subjek:** Rencana merilis prototipe/versi web *Star-Siphon* (*Working Title*, 2.5D, aset AI, Godot 4 + GDScript + *Compatibility/WebGL2*) di **Playgama** dan **CrazyGames** untuk mencari modal awal Steam ($100 *Steam Direct* + pemasaran/lokalisasi).
**Referensi Internal:** [gdd-v1.md](file:///c:/Godot/Prototype%20Save%20Planet/Star-Siphon/docs/GDD/gdd-v1.md) · [market-research-steam-itch.md](file:///c:/Godot/Prototype%20Save%20Planet/Star-Siphon/docs/research/market-research-steam-itch.md)

> **Catatan Metodologi & Label Data:**
> - **Fakta Resmi:** Diambil langsung dari dokumentasi resmi/API/wiki live pemilik platform (*CrazyGames Docs*, *Playgama Wiki via MCP*, *Valve/Steamworks*, *itch.io Docs*, *U.S. Copyright Office*, *Godot Engine Docs*).
> - **Studi Kasus / Estimasi:** Angka pendapatan dari *postmortem* developer (Reddit/blog/video), survei media, atau estimasi pihak ketiga (*Boxleiter*, *Game Oracle*). Data ini **bukan** jaminan atau rata-rata resmi platform.
> - **Implikasi untuk Star-Siphon:** Kesimpulan teknis dan bisnis konkret berdasarkan [gdd-v1.md](file:///c:/Godot/Prototype%20Save%20Planet/Star-Siphon/docs/GDD/gdd-v1.md).
> - **Belum Terkonfirmasi:** Klaim yang tidak dipublikasikan di dokumen resmi akan ditandai secara eksplisit (tidak dikarang).

---

## Ringkasan Eksekutif

1. **Modal $100 Steam dari Web Portal Realistis? Ya, tapi butuh *retention* kuat & waktu—bukan uang cepat.** Di CrazyGames, game yang gagal menembus *Full Launch* mendapat **$0** (iklan dimatikan saat *Basic Launch*). Bahkan setelah lolos, *benchmark* anekdotal komunitas menunjukkan RPM hanya ~**€1,20–$3,00 per 1.000 *play*** (~50K–100K *play* bisa cuma menghasilkan $40–$150 kotor, sementara ambang *payout* CrazyGames **€100** dan Playgama **$100**).
2. **Playgama & CrazyGames TIDAK berkonflik, dan keduanya TIDAK menghalangi rilis Steam.** Playgama bersifat *non-exclusive* dan secara eksplisit **tidak** mengirim game ke CrazyGames/Poki atas nama developer—Anda mengirim langsung ke CrazyGames secara terpisah. Steamworks dan *Steam Next Fest* juga tidak mensyaratkan eksklusivitas demo.
3. **Aset AI diperbolehkan di portal web & Steam, TAPI ada jebakan kualitas dan komersial:**
   - **Playgama** secara eksplisit melarang game *"fully AI-generated without substantial human refinement"* (aturan `4.3.1` & `4.3.3`) serta melarang audio hasil sintesis kode/AI beep (aturan `3.3.2`).
   - **Steam** mewajibkan pengungkapan *Pre-Generated AI Content* yang dikonsumsi pemain di halaman toko (bukan *efficiency tools* internal). Data pihak ketiga menunjukkan korelasi signifikan antara label AI dan turunnya jumlah ulasan/sentimen pemain di Steam.
   - **Hak Cipta AS (USCO Jan 2025):** Output AI murni **tidak dapat didaftarkan hak ciptanya** (*public domain* secara efektif), kecuali terdapat kontribusi kreatif manusia yang substansial (*paint-over*, komposisi, modifikasi).
4. **Kendala Teknis Terbesar untuk Godot 4 + 2.5D + Aset AI di Web:**
   - File `.wasm` kosong Godot 4.3–4.6 berukuran **~38–42 MB mentah** (~**8,8–10 MB Gzip** / ~**7,5–8 MB Brotli**). Karena *Star-Siphon* memakai **2.5D** (mesh 3D *low-poly* + sprite 2D), Anda **tidak bisa** memangkas modul 3D dari template WASM—sehingga kompresi server **Brotli**, ukuran tekstur kecil, dan *lazy loading* wajib agar lolos batas awal **≤ 50 MB** (CrazyGames), **≤ 20 MB** (beranda mobile CrazyGames), dan **≤ 30 MB** (YouTube Playables via Playgama).
   - Mode audio *single-threaded* Godot 4.3+ (`Sample`) **tidak mendukung efek audio bus** (termasuk *low-pass filter* yang direncanakan di **Beat 2 "The Vacuum Silence"** pada [gdd-v1.md](file:///c:/Godot/Prototype%20Save%20Planet/Star-Siphon/docs/GDD/gdd-v1.md)).

---

## Tabel Perbandingan Cepat: CrazyGames vs. Playgama vs. Steam

| Aspek | CrazyGames | Playgama | Steam (Target Akhir) |
| --- | --- | --- | --- |
| **Model Distribusi** | Portal tunggal (*direct submission*) | Hub multi-portal (*Playgama.com* + YouTube Playables, MSN, Xiaomi, Facebook, GameSnacks, dll.) | Toko PC berbayar (*Steam Direct*) |
| **Revenue Share** | *Tidak dipublikasikan di dokumen publik* *(est. komunitas ~40–60%)* | **50%** (*Qualification*, Playgama.com & iframe partner); **75%** (YouTube Playables); **70%/80%/90%** (*tiered* pihak ketiga) | **70%** developer (potongan Valve 30% standar) |
| **Tahap Uji Awal** | *Basic Launch* (7–21 hari, ≥500 *play*, **tanpa iklan**) | *Qualification* di `playgama.ai` (iklan aktif, **50% share**, IAP nonaktif) | *Demo* / *Steam Next Fest* (opsional) |
| **Ambang *Payout*** | **€100** | **$100 USD** *(request manual)* | $100 *(per aturan Steamworks; cek portal)* |
| **Metode Pembayaran** | **Tipalti** (Wire, ACH/Direct Deposit, eCheck, PayPal sesuai negara) | **Bank Transfer, PayPal, Wise, Crypto** | Transfer bank (*wire*) |
| **Eksklusivitas** | Non-eksklusif untuk *store* native (Steam/mobile); tidak meng-*iframe* game dari portal web pesaing | **Non-eksklusif** (sublicense); **tidak** submit ke CrazyGames/Poki | **Non-eksklusif** (termasuk demo *Next Fest*) |
| **Batas Build** | Awal **≤ 50 MB** (**≤ 20 MB** beranda mobile), Total **≤ 250 MB**, ≤ 1.500 file | Arsip **≤ 300 MB**, memori awal **< 2 GB** *(partner lebih ketat: YT ≤ 30 MB, GameSnacks < 15 MiB awal, MSN < 50 MB)* | Tidak relevan untuk web |
| **Kebijakan Aset AI** | Tidak ada larangan/label khusus di dokumen publik; tanggung jawab IP pada dev | **Boleh, dengan syarat ketat** (`4.3.1`, `4.3.3`): wajib *human refinement* substansial; YT menolak *pure AI* | **Wajib *disclosure*** *Pre-Generated / Live-Generated* pada halaman toko |

---

## 1. CrazyGames: Ketentuan Developer, Monetisasi & Teknis

### Fakta Resmi (`docs.crazygames.com` & `developer.crazygames.com`)
*Sumber utama: [CrazyGames Docs](https://docs.crazygames.com/) (bagian *Launch Process*, *Requirements / Technical*, *Ads*, *Data Module*, *Godot*, *Payouts*) dan [CrazyGames Developer Portal](https://developer.crazygames.com/).*

- **Alur Rilis 2 Tahap (*Basic Launch* vs *Full Launch*):**
  - **Basic Launch:** Tahap uji coba awal selama **7–21 hari** (selesai setelah tayang minimal 7 hari **dan** mencapai ≥ **500 *plays***, atau ditutup otomatis pada hari ke-21 jika belum mencapai 500 *plays*). SDK bersifat opsional, **monetisasi/iklan dimatikan** untuk mengukur retensi organik. KPI utama: *Average Play Time* (game sukses sering mencapai **10+ menit**), *Day 1 Retention*, *conversion to gameplay*, dan *CTR*.
  - **Full Launch:** Rilis global bagi game yang lolos KPI *Basic Launch* dan *Full QA review*. **Integrasi CrazyGames SDK wajib**, iklan aktif, dan pembagian hasil mulai berjalan.
- **Revenue Share & IAP:**
  - Sumber utama adalah pembagian hasil iklan (*midgame*, *rewarded*, *banner*) + *in-game purchases* opsional via **Xsolla** (hanya untuk game terpilih/undangan).
  - **Belum Terkonfirmasi di Dokumen Publik:** Persentase pasti *revenue share* CrazyGames **tidak dipublikasikan** di `docs.crazygames.com` publik; ketentuan spesifik/klausul individual tersedia di dalam perjanjian di [CrazyGames Developer Portal](https://developer.crazygames.com/).
- **Eksklusivitas & Peluncuran Lanjutan ke Steam:**
  - Menerbitkan game di platform *native* seperti **Steam, Google Play, Apple App Store, atau Facebook** **tidak memengaruhi kelayakan** *ad revenue share* di CrazyGames.
  - CrazyGames tidak melakukan *iframe* terhadap game yang di-host di portal browser pesaing. Perjanjian eksklusivitas khusus (jika ditawarkan) bersifat opsional/terpisah di luar peluncuran standar.
- **Ambang & Jadwal *Payout*:**
  - Minimum **€100** saldo belum dibayar (di bawah €100 diakumulasi/*rollover* ke bulan berikutnya).
  - Diproses **bulanan** melalui **Tipalti**: *self-billing invoice* dibuat pada **tanggal 15 bulan berikutnya**. Secara kontraktual tertulis **NET 60**, tetapi dokumentasi menyatakan pembayaran umumnya diproses lebih cepat pada paruh kedua bulan tersebut.
  - Metode via Tipalti: *Wire Transfer*, *Direct Deposit/ACH*, *eCheck*, *PayPal* (ketersediaan spesifik untuk **Indonesia** ditentukan oleh Tipalti saat *onboarding* di `Account → Billing`). Developer non-AS umumnya diminta mengisi formulir pajak **W-8BEN** (individu) atau **W-8BEN-E** (badan usaha) secara digital di Tipalti.
  - **Belum Terkonfirmasi:** Besaran potongan biaya *transfer/FX* Tipalti untuk rekening bank Indonesia harus dicek langsung saat *onboarding* `Account → Billing`.
- **Persyaratan Teknis & QA:**
  - **Ukuran Unduhan Awal (*Initial Download Size*):** **≤ 50 MB** (diukur sejak awal *loading* hingga *event* `gameplayStart()` pertama bila SDK terpasang; jika tanpa SDK, berlaku untuk total ukuran file). Untuk masuk **beranda mobile (*Mobile Homepage*)**: **≤ 20 MB**.
  - **Ukuran Total Maksimum:** **≤ 250 MB** (atau ≤ 50 MB tanpa SDK).
  - **Jumlah File:** **≤ 1.500 file**.
  - **Kompresi Wajib:** Hanya mendukung build terkompresi (**Brotli** direkomendasikan, atau **Gzip**); build tanpa kompresi tidak didukung. Wajib memakai **relative paths**.
  - **Browser & Perangkat:** Chrome, Edge, Safari, serta **Chromebook / Chromium OS (RAM 4 GB)**. Wajib mendukung kontrol **mouse, keyboard, dan touch** sesuai platform.
  - **Standar Visual/Konten:** Teks terbaca (min. **11 px** pada *iframe* 800×450), fisika konsisten di berbagai *refresh rate* (60 Hz vs 144 Hz / 165 Hz), bahasa **Inggris wajib** (*default/fallback*), rating konten setara **PEGI-12**.
- **Persyaratan CrazyGames SDK & Godot 4:**
  - Skrip `https://sdk.crazygames.com/crazygames-sdk-v3.js` di `<head>` `index.html`, di-bridge di Godot 4 via `JavaScriptBridge` atau template/addon komunitas (`CrazySDK`).
  - **Single-threaded Web Export** dianjurkan agar tidak memerlukan header COOP/COEP (`SharedArrayBuffer`) yang dapat merusak skrip iklan pihak ketiga. (Godot 4 C# tidak didukung untuk Web, tapi *Star-Siphon* memakai GDScript sehingga aman.)
  - **`gameplayStart()` / `gameplayStop()`:** Wajib dipanggil saat *gameplay* aktif dimulai/dijeda/selesai; jangan memanggil `gameplayStart()` terlalu awal saat masih *splash screen*. *(Catatan: `loadingStart`/`loadingStop` ditangani otomatis pada alur ekspor web Godot.)*
  - **Midgame Ads:** Maksimal **1 iklan per 3 menit** (diatur otomatis oleh SDK—tidak perlu membuat *timer cooldown* sendiri; tangani error `adCooldown` dengan mulus). Hindari di awal sesi (3–5 menit pertama) dan jangan dipasang di tombol navigasi menu/toko.
  - **Rewarded Ads:** Wajib bersifat *opt-in*, hadiah jelas, tidak boleh digabung membingungkan dengan *midgame ad* di antara level. Audio & *gameplay* wajib *pause* pada `adStarted` dan *resume* pada `adFinished`/`adError`.
  - **Data Module (Save Data):** API *key-value* string/JSON (`setItem`, `getItem`, `removeItem`) yang tersinkronisasi antar perangkat bagi pemain *login* (dan *fallback* ke `localStorage` untuk *guest*). Wajib mengaktifkan toggle **Progress Save** di Developer Portal agar tidak memicu error `dataModuleDisabled`.
- **Kebijakan Aset AI:**
  - Tidak ditemukan larangan, batasan khusus, atau kolom *disclosure* AI di dokumentasi publik `docs.crazygames.com`. Penilaian fokus pada QA teknis, visual, dan KPI *Basic Launch*. Tanggung jawab kepatuhan hak cipta/lisensi model AI tetap berada di pihak developer.

### Studi Kasus / Estimasi Pendapatan Realistis (Anekdotal!)
> ⚠️ **Peringatan:** Semua angka di bawah bersumber dari *postmortem* komunitas (`r/gamedev`, `r/IndieDev`, blog/video developer), **bukan** data rata-rata resmi CrazyGames. Pendapatan sangat dipengaruhi *CTR*, negara pemain, *average playtime*, dan rasio *rewarded ad*.

- **Kisaran RPM komunitas:** ~**€1,20 – $3,00 per 1.000 *plays*** (umumnya dikutip kasar ~$1 / 1.000 *plays* untuk sesi standar).
- **Contoh performa rendah–menengah:**
  - ~500 *plays*/hari dengan *playtime* 15 menit dilaporkan menghasilkan ~**$1,50/hari** (~$45/bulan).
  - Satu *postmortem* Reddit mencatat ~**100.000 *plays*** (55.000 pemain unik) hanya menghasilkan ~**$40**.
  - Laporan lain mencatat ~**10.000+ pemain** menghasilkan ~**$10**, atau ~**24.000 *plays*** berakhir di kisaran **$50–$100 total** dan sempat **"tertahan" di bawah ambang *payout* €100**.
- **Skala besar (outlier):** Mencapai **$15.000** biasanya menuntut sekitar **1 juta – 15 juta *plays*** dengan retensi & penempatan *rewarded ad* yang kuat.
- **Estimasi kasar *revenue share* (komunitas):** Developer umumnya memperkirakan porsi **40%–60%** *(belum terkonfirmasi resmi di dokumen publik)*.

### Implikasi untuk Star-Siphon
- **Cocok untuk genre?** *Short active incremental* cocok dengan karakter pemain web (*instant hook*, dopamin cepat, mudah dipahami tanpa teks panjang), **asalkan** tutorial/awal permainan tidak memakai teks radio Dr. Nara yang panjang.
- **Risiko modal $100:** Jangan berharap rilis satu prototipe otomatis langsung cair €100 dalam 1 bulan. Butuh **lolos *Basic Launch*** (target *playtime* ≥ 8–10 menit) **dan** setidaknya puluhan hingga ratusan ribu *play* setelah *Full Launch* hanya untuk melewati ambang **€100**.
- **Keuntungan sekunder:** Validasi KPI nyata (*playtime*, D1 retention, CTR thumbnail) secara gratis sebelum membayar $100 *Steam Direct*.

---

## 2. Playgama: Hub Distribusi, Ketentuan, Pembayaran & Kebijakan AI

### Fakta Resmi (`wiki.playgama.com` — diverifikasi langsung via Playgama MCP)
*Sumber utama: [Game Requirements](https://wiki.playgama.com/playgama/game-requirements.md), [Technical Requirements](https://wiki.playgama.com/playgama/game-requirements/technical-requirements.md), [Advertising & Payments Requirements](https://wiki.playgama.com/playgama/game-requirements/advertising-requirements.md), [UX Requirements](https://wiki.playgama.com/playgama/game-requirements/user-experience-requirements.md), [Content Requirements](https://wiki.playgama.com/playgama/game-requirements/content-requirements.md), [Platform-Specific Requirements](https://wiki.playgama.com/playgama/game-requirements/platform-specific-requirements.md), [Bridge SDK API](https://wiki.playgama.com/playgama/bridge-sdk/api.md), [Bridge SDK Setup (Godot)](https://wiki.playgama.com/playgama/bridge-sdk/setup.md), [Performance & Optimization](https://wiki.playgama.com/playgama/guides/performance-and-optimization.md), [Monetization Best Practices](https://wiki.playgama.com/playgama/guides/monetization/best-practices.md), [Payments FAQ](https://wiki.playgama.com/faq/payments), dan [Developer Terms](https://developer.playgama.com/terms).*

- **Cara Kerja (Hub Multi-Portal & *Qualification*):**
  - Playgama mendistribusikan satu build HTML5 (berbasis *Playgama Bridge SDK*) ke portal `playgama.com`, jaringan *iframe* mitra, serta kanal besar yang dikelola lewat akun *master publisher* Playgama: **YouTube Playables, MSN, Xiaomi, Microsoft Store, Facebook, GameSnacks by Google, Samsung, Lagged, Discord, Reddit** (*TikTok saat ini sedang dijeda karena trafik rendah*).
  - **Qualification (`playgama.ai` Sandbox):** Tahap uji publik awal dengan pemeriksaan otomatis (*Bridge ≥ 2.2.0*, memori puncak awal < 2 GB). Selama tahap ini: *request* ke server eksternal diblokir, IAP dinonaktifkan, hanya autentikasi Playgama yang aktif, dan **iklan tetap menghasilkan *revenue share* 50%**. Masuk katalog/partner tetap memerlukan moderasi manual.
- **Revenue Share:**
  - **Qualification, `playgama.com`, & jaringan *iframe* mitra:** **50%** *Net Revenue*.
  - **YouTube Playables:** **75%** (dihitung terpisah).
  - **Platform pihak ketiga lain (*tiered ladder* bulanan):**
    - **70%** pada $1.000 pertama *Net Revenue* bulanan
    - **80%** pada $2.000 berikutnya ($1.000–$3.000)
    - **90%** di atas $3.000
- **Ambang, Jadwal & Metode *Payout* (Termasuk Konteks Indonesia):**
  - Minimum **$100 USD** akumulasi kompensasi bersih (*rollover* jika belum tercapai). **Tidak cair otomatis**—developer wajib mengajukan penarikan manual di *Developer Console → Payouts*. Jika perjanjian berakhir di bawah $100, saldo di bawah minimum dapat hangus (§6.3 Developer Terms; Playgama dapat mengesampingkan ambang atas permintaan).
  - Jadwal kontraktual: hingga **60 hari kerja** setelah Playgama menerima dana dari pengiklan/platform pihak ketiga.
  - Metode didukung: **Bank transfer, PayPal, Wise, dan Crypto**. *(Catatan praktis untuk developer Indonesia: **Wise**, **PayPal**, dan **Bank transfer / Crypto** tercantum resmi; namun **besaran biaya transaksi, kurs, atau persyaratan KYC/pajak khusus Indonesia tidak dirinci di wiki publik** — **belum terkonfirmasi**, cek langsung di [Developer Portal](https://developer.playgama.com/).)*
- **Eksklusivitas & Hubungan dengan CrazyGames / Steam:**
  - Lisensi default bersifat **non-eksklusif** (*sublicense*); developer mempertahankan hak penuh atas IP game.
  - **Apakah Playgama mengirim ke CrazyGames? TIDAK.** Dokumentasi Playgama secara eksplisit menyatakan Playgama **tidak** melakukan *submission* ke **CrazyGames** atau **Poki** atas nama developer; keduanya adalah platform *self-submission* langsung oleh developer.
  - **Konflik?** Tidak ada konflik kebijakan antara rilis di Playgama, CrazyGames, dan Steam. Namun secara teknis, **jangan mencampur inisialisasi SDK** yang bertabrakan di dalam satu *export build*—pisahkan *export preset* atau *flag* fitur per portal.
- **Persyaratan Teknis & Build (Umum vs. Partner):**
  - **Umum (`1.3`):** Total arsip **≤ 300 MB** (`1.3.1`), `index.html` di root arsip dan nama file/folder **hanya karakter Latin** (`1.3.2`), puncak memori saat *startup* **< 2 GB** (`1.3.3`). Dilarang memuat sumber daya eksternal atau analitik pihak ketiga seperti GA4 (`1.2.4–1.2.5`).
  - **Target performa panduan resmi:** Unduhan awal **< 5 MB (maks. < 20 MB)**, waktu ke *frame* pertama yang bisa dimainkan **< 5 detik (maks. < 10 detik)**, memori mobile **< 300–500 MB**.
  - **Batas Partner Jauh Lebih Ketat** ([Platform-Specific Requirements](https://wiki.playgama.com/playgama/game-requirements/platform-specific-requirements.md)):
    - **YouTube Playables** ([detail](https://playgama.com/publish-your-game-on-youtube-playables/)): build awal **≤ 30 MB**, wajib dukung *portrait* & *landscape* tanpa *black/blur sidebar*, ≤ 8.000 file, tanpa karakter spesial/spasi pada nama file, *playtime* ideal > 8 menit.
    - **MSN** ([detail](https://playgama.com/how-to-publish-game-on-msn)): build **< 50 MB**, *landscape* (atau keduanya). Hanya 2–4 game/partner/bulan; wajib lolos platform lain dulu.
    - **GameSnacks (Google):** unduhan awal **< 15 MiB**, total **< 100 MiB**, tiap file **< 10 MiB**, wajib *portrait* 9:16, *playable* < 15 detik di 10 Mbps.
    - **Xiaomi:** **≤ 100 MB**, *loading* < 15 detik, Android.
    - **Facebook:** **≤ 200 MB**, **≤ 500 file**, *loading* ideal < 3 detik.
- **Persyaratan Wajib Playgama Bridge SDK & Godot 4:**
  - **Plugin Godot 4 Resmi:** [bridge-godot-4 releases](https://github.com/playgama/bridge-godot-4/releases) diletakkan di `res://addons`, diaktifkan dan ditaruh **paling pertama di AutoLoad**, lalu pilih *Custom HTML Shell*: `res://addons/playgama_bridge/template/index.html`.
  - **8 Langkah Wajib (`api.md`):**
    1. Sertakan `playgama-bridge-config.json` di sebelah `index.html`.
    2. Muat & inisialisasi Bridge *pertama* secara sinkron di `<head>` (bukan `async`).
    3. Ambil bahasa **hanya** dari `platform.language` (`3.4.2`); **Inggris wajib** default/fallback (`3.4.1`).
    4. Simpan/muat progres **hanya** melalui modul **`storage`** (`3.2.1`) — **dilarang** memakai `localStorage`, `sessionStorage`, `IndexedDB`, cookie, atau `user://` Godot secara langsung!
    5. Kelola status **`pause`** dan **`platform.isAudioEnabled`** (`3.3.4–3.3.5`): mulai *mute* jika `false`, hentikan suara saat tab diminimalkan atau iklan terbuka.
    6. Kirim `platform.sendMessage('game_ready')` hanya saat *frame* pertama benar-benar interaktif (bukan di *loading screen*).
    7. Panggil `showInterstitial()` pada jeda alami (transisi *run*, *game over*, menu). **Dilarang membuat *timer cooldown* sendiri**—Bridge mengatur jeda platform (umumnya 120–240 detik).
    8. Sembunyikan fitur yang tidak didukung platform (`isRewardedSupported`, `payments.isSupported`, `leaderboards.type`, `isExternalLinksAllowed`, dll.).
  - **Aturan UX/Audio Penting Lain yang Sering Membuat Game Ditolak:**
    - **`3.3.2` (Audio):** Wajib file audio terkompresi **OGG atau MP3** yang diproduksi/direkam. **Suara yang disintesis lewat kode (seperti *procedural Web Audio tones* buatan agen AI) TIDAK diterima!**
    - **`1.5.2` (Tombol Esc):** Dilarang memakai tombol `Esc` (dipesan browser untuk keluar *fullscreen*).
    - **`1.5.4` & `1.4.7`:** Sembunyikan kontrol sentuh di desktop (cek `device.type`, bukan lebar layar) dan sembunyikan petunjuk keyboard (*WASD/Space*) di mobile.
    - **`1.6.8`:** Wajib tetap terisi penuh & tanpa elemen tumpang tindih pada jendela **persegi 1:1**!
    - **`2.2.4`:** Iklan *rewarded* untuk *revive/continue* maksimal **1× per percobaan**.
- **Kebijakan Aset AI di Playgama (`4.3` — SANGAT KETAT soal kualitas!):**
  - **`4.3.1`:** AI **diizinkan** untuk aset, cerita, logika, dan mekanik. Namun **"Fully AI-generated games without substantial human refinement of the visuals are not accepted."**
  - **`4.3.2`:** UI harus dirancang khusus untuk game ini — **dilarang** memakai *emoji* sebagai ikon atau tampilan *template default* hasil AI.
  - **`4.3.3`:** Harus memiliki gaya visual kohesif sendiri. **Bentuk polos, gambar AI mentah tanpa edit, dan aset stok apa adanya TIDAK memenuhi syarat.**
  - **`4.3.4`:** Game harus terasa tuntas (audio cocok dengan aksi, tujuan & progresi jelas).
  - **`4.3.5`:** Harus membawa ide/mekanik orisinal — *reskin template clicker* tidak diterima.
  - **Aturan Mitra Tambahan:** **YouTube Playables** menolak game yang dibuat utamanya/sepenuhnya dengan GenAI tanpa nilai tambah berarti; **Microsoft Store** memprioritaskan game *"no obvious AI-generated feel"*.

### Implikasi untuk Star-Siphon
- **Hati-hati aturan `4.3.1–4.3.3` & `3.3.2`:** Jika sprite/tekstur AI hanya ditempel mentah dengan warna tidak seragam atau SFX dibuat pakai *beeper* prosedural, build akan **ditolak moderasi Playgama**. Lakukan *post-processing* nyata (*pixelation*, *palette quantization* seragam, *hand-cleanup* tepi/siluet, UI khusus sci-fi, dan file SFX/BGM `.ogg`/`.mp3` sungguhan).
- **Wajib abstraksi *SaveManager* & *PlatformService*:** Karena Playgama **melarang** `user://` langsung (`3.2.1`) sementara CrazyGames memakai *Data Module* dan Steam memakai file lokal/`Steam Cloud`, bangun satu lapisan abstraksi (`SaveAdapter` / `PortalBridge`) sejak hari pertama agar satu basis kode GDScript bisa mengekspor ke 3 target dengan mulus.
- **Konflik orientasi/layout dengan GDD:** GDD saat ini mengasumsikan *wide framing* 16:9 desktop. Agar lolos aturan `1.6.8` (1:1) Playgama dan *mobile* CrazyGames, desain UI harus responsif sejak prototipe—dan hindari *hardcode* teks keyboard seperti `SPACE` / `RMB` ketika di mobile (`1.4.7`).

---

## 3. Kebijakan Generative AI Steam, Next Fest, itch.io & Realitas Pasar (2024–2026)

### Fakta Resmi

1. **Steam / Valve — *AI Content Survey* (diumumkan Jan 2024 + klarifikasi *efficiency tools*):**
   - *Sumber: [Pengumuman Resmi Valve (Jan 2024)](https://store.steampowered.com/news/group/4145017/view/3862463747997849618).*
   - **Pre-Generated AI Content:** Segala konten (seni, suara, narasi, lokalisasi, materi pemasaran *capsule/screenshot/trailer*) yang dibuat dengan bantuan AI saat pengembangan dan **ikut dikirim/dikonsumsi pemain** **WAJIB diungkapkan** di *Content Survey*. Ringkasannya ditampilkan secara publik di halaman toko Steam. Valve meninjaunya dengan standar *Steam Distribution Agreement* (bebas konten ilegal/melanggar hak cipta dan sesuai materi pemasaran).
   - **Live-Generated AI Content:** Konten yang dihasilkan AI secara langsung *saat game berjalan* (tidak direncanakan untuk *Star-Siphon*). Wajib diungkapkan **beserta *guardrails*** pencegah konten ilegal/berbahaya.
   - **Pengecualian *Efficiency Tools*:** Valve mengklarifikasi pada *Content Survey* bahwa alat bantu produktivitas di belakang layar (misalnya asisten kode AI/debugging di IDE atau *moodboard* internal yang tidak ikut dikirim ke pemain) **bukan** fokus pengungkapan ini.
   - **Jaminan Legal / Kepemilikan:** Di bawah *Steam Distribution Agreement*, developer bertanggung jawab menjamin memiliki hak/lisensi legal untuk mendistribusikan seluruh aset di dalam game dan tidak melanggar kekayaan intelektual pihak ketiga. *(Catatan: AI disclosure dapat memperpanjang/memicu ketelitian *review* toko bila terlihat berisiko melanggar IP, namun Valve mengizinkan sebagian besar game AI selama legal dan jujur.)*

2. **itch.io — *Generative AI Disclosure & Auto-Tags*:**
   - *Sumber: [itch.io Quality Guidelines — AI Disclosure](https://itch.io/docs/creators/quality-guidelines#ai-disclosure).*
   - Form *disclosure* membagi kategori menjadi **Graphics, Sound, Text & Dialog, Code**.
   - Memilih **Yes** otomatis memberi tag `AI Generated` + sub-tag terkait (**berlaku bahkan jika output AI diedit berat oleh manusia sesudahnya**). Memilih **No** memberi tag `No AI`.
   - **Wajib** secara ketat untuk *Game Assets*, *Soundtracks*, *Tabletop/Physical Games*, *Books*, dan *Comics* (pelanggaran menyebabkan halaman **dikeluarkan dari indeks pencarian/browse**). Unggahan massal *low-effort* ("AI slop") dapat dikenai penalti kualitas. Pengguna dapat memfilter hasil pencarian berdasarkan `No AI`.

3. **Hak Cipta Aset AI — U.S. Copyright Office (Jan 2025):**
   - *Sumber: [USCO Report Part 2: Copyrightability (29 Jan 2025)](https://www.copyright.gov/ai/Copyright-and-Artificial-Intelligence-Part-2-Copyrightability-Report.pdf).*
   - **Output AI murni TIDAK dapat didaftarkan hak ciptanya** di AS karena syarat mutlak *human authorship*. Prompt teks sedetail apa pun **tidak** dianggap kepengarangan kreatif atas gambar yang dihasilkan.
   - **Bisa dilindungi sebagian (*human-in-the-loop*):** Jika input kreatif manusia (misal sketsa asli) masih terlihat jelas pada output, atau jika manusia melakukan modifikasi/pelukisan ulang (*paint-over*) dan seleksi/komposisi kreatif yang substansial—perlindungan hanya berlaku pada bagian kontribusi manusia tersebut.
   - **Risiko komersial praktis:** Secara hukum Anda tetap boleh menggunakan aset AI secara komersial (jika *Terms of Service* model AI mengizinkan dan tidak melanggar hak pihak ketiga), **tetapi kompetitor secara hukum dapat meniru/mengambil sprite AI mentah Anda** karena aset tersebut tidak punya perlindungan hak cipta eksklusif. *(Pendaftaran hak cipta di AS juga mewajibkan pengungkapan jika bagian AI > de minimis.)*

### Data Pasar & Sentimen Pemain (Studi Pihak Ketiga / Media 2025–2026)

- **Prevalensi & Pendapatan (*Totally Human Media* — Ichiro Lambe):**
  - Sekitar **20% (1 dari 5)** game baru yang rilis di Steam pada pertengahan 2025 mengungkapkan penggunaan GenAI (`7.818` judul / ~7% katalog Steam; meningkat ke **`10.258` judul / ~8% katalog** pada akhir 2025) — [Artikel 1](https://totallyhuman.io/articles/the-new-surprising-number-of-steam-games-that-use-genai).
  - **Sekitar 60%** pengungkapan menyangkut **aset visual** (karakter, latar, tekstur).
  - Total estimasi *gross revenue* kolektif (metode *Boxleiter: ulasan × harga × 35*) mencapai ~**$660 juta** — [Artikel 2](https://totallyhuman.io/articles/games-with-ai-disclosures-have-grossed-an-estimated-660m-on-steam). **Namun distribusinya sangat timpang (*long tail*):** dari 10.258 judul, **9.556 judul (93%+)** berpendapatan kotor **< $10.000**; hanya 12 game > $10 juta (kebanyakan judul besar/fenomena seperti *inZOI*, *Stellaris*, *Supermarket Simulator*).
- **Dampak Sentimen / "Stigma AI" (*Game Oracle* — Ross Burton, ~10.000 game komersial Steam Jan–Okt 2025):**
  - Game yang mengungkapkan GenAI tercatat menerima sekitar **53% lebih sedikit ulasan** pada bulan pertama (median kasar ~4 vs ~7 ulasan) dan **rating median ~4% lebih rendah** pada judul dengan 100+ ulasan ([Game Oracle](https://www.game-oracle.com/blog/ai-update-2)).
  - **Catatan Objektif:** Ini adalah **korelasi, bukan murni sebab-akibat** (banyak game *shovelware* berbiaya nol berada di kelompok AI sehingga menurunkan median). Namun tetap menunjukkan adanya risiko resistensi nyata di sebagian komunitas inti Steam.
- **Konteks *Short Active Incremental*:** Seperti dibahas di [market-research-steam-itch.md](file:///c:/Godot/Prototype%20Save%20Planet/Star-Siphon/docs/research/market-research-steam-itch.md), banjir *incremental* berbiaya rendah pada 2025–2026 membuat pemain semakin kritis terhadap *art style* tidak konsisten (*AI slop*) dan teks *flavor* generik.

### Implikasi untuk Star-Siphon
- **Jangan sembunyikan pengungkapan di Steam/itch.io:** Jika aset AI tetap ada di build rilis Steam, wajib isi *Content Survey* secara jujur (berisiko *delisting/ban* jika ketahuan berbohong).
- **Mitigasi risiko komersial & IP:** Untuk versi web awal, aset AI dengan *pipeline* kohesif (*pixelation* + *palette quantization* terpadu + edit manual) sah dan cepat. Namun jika modal dari web/prototipe terkumpul sebelum peluncuran Steam penuh, pertimbangkan **menghapus atau melukis ulang (*hand-rework* / komisi seniman)** setidaknya untuk *key art* (Steam Capsule), UI, dan sprite hero (rig & kristal) guna menekan stigma ulasan **sekaligus** memperkuat kepemilikan hak cipta.

---

## 4. Kendala Teknis Ekspor Web Godot 4 untuk 2.5D + Aset AI

*Sumber resmi: [Exporting for the Web](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_the_web.html), [Importing Images](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_images.html), [Exporting Projects](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html).*

### A. Ukuran File WASM Godot 4 vs. Batas Portal Web
*(Fakta teknis + benchmark komunitas Godot 4.3–4.6 untuk template rilis resmi)*

| Komponen / Metode | Ukuran Mentah (*Uncompressed*) | Transfer *Gzip* | Transfer *Brotli (`-q 11`)* | Kelayakan Portal |
| --- | --- | --- | --- | --- |
| **WASM kosong resmi (Godot 4.3–4.6)** | **~38 – 42 MB** | **~8,8 – 10 MB** | **~7,5 – 8 MB** | Lolos CG (≤50 MB), rawan mepet **CG Mobile (≤20 MB)** & **YT (≤30 MB)** jika aset besar |
| **Custom WASM *build profile* (tanpa 3D/XR)** | **~16 – 17 MB** | — | **~2,7 – 3,2 MB** | **TIDAK berlaku penuh** bila *Star-Siphon* tetap memakai mesh 3D (Bumi/stasiun) |

- **Implikasi Anggaran Aset:** Dengan `.wasm` resmi (~8 MB Brotli / ~10 MB Gzip, atau ~40 MB mentah), jika portal menghitung **ukuran transfer terkompresi**, Anda masih punya ruang ~10–12 MB aset untuk beranda mobile CrazyGames (20 MB) dan ~20 MB untuk YouTube Playables (30 MB). **Peringatan:** Karena arsip `.zip` mentah tetap harus dihitung terhadap batas *uncompressed* di beberapa pengecek otomatis (Playgama cek ukuran arsip ≤ 300 MB; GameSnacks < 10 MiB per file!), **pastikan tidak ada satu file pun > 10 MiB jika menarget GameSnacks**, dan jaga total `.pck` awal sekecil mungkin (< 10 MB).
- *Catatan versi:* Pastikan versi Godot yang dipilih stabil dan **Thread Support tetap OFF** (*default* sejak Godot 4.3) untuk menghindari header COOP/COEP (`SharedArrayBuffer`).

### B. Keterbatasan Renderer `Compatibility` (WebGL2) untuk 2.5D
Ekspor Web Godot 4 **selalu** memakai renderer `Compatibility` (OpenGL ES 3.0 / WebGL2):
1. **Tanpa HDR Internal:** Gradien warna gelap rentan mengalami *color banding* — relevan langsung bagi latar **Nebula Aether gelap** pada [gdd-v1.md](file:///c:/Godot/Prototype%20Save%20Planet/Star-Siphon/docs/GDD/gdd-v1.md) (gunakan *dithering* di shader!).
2. **Batas Lampu & *Shadow Quirk*:** Maksimal **8 lampu dinamis per mesh**. Saat *shadow* diaktifkan pada lampu di *Compatibility*, Godot memakai *multi-pass* dalam ruang warna **sRGB** (bukan *linear*) sehingga pencahayaan tampak jauh lebih gelap — perlu kompensasi nilai *Energy* lampu.
3. **Efek Screen-Space & Outline:** SSAO, SSR, dan *outline* berbasis *depth buffer* penuh tidak tersedia; *Glow* layar penuh boros *bandwidth* pada GPU mobile/WebGL2.
4. **Presisi Depth Buffer (Z-Fighting):** Lapisan 2.5D yang bertumpuk rapat rawan *Z-fighting*/*flicker* — atur jarak kedalaman/render priority eksplisit.
5. **Partikel (`GPUParticles` vs `CPUParticles`):** `GPUParticles2D/3D` dengan shader kompleks dapat bermasalah di browser/driver mobile lawas; sediakan uji perangkat nyata atau *fallback* `CPUParticles` bila perlu.
6. **Normal Maps 2D/3D:** Didukung, namun penggunaan masif pada banyak sprite 2D beresolusi tinggi membebani *fill-rate* WebGL2/Chromebook 4 GB RAM.

### C. Jebakan Gambar AI Resolusi Tinggi & Kompresi Tekstur
| Mode Kompresi Import Godot | Ukuran di Disk / `.pck` | Penggunaan RAM/VRAM GPU | Cocok untuk |
| --- | --- | --- | --- |
| **Lossy (WebP)** | **Sangat kecil** | **Tinggi (didekompresi ke RGBA mentah di RAM/VRAM!)** | Sprite 2D & UI (*tanpa artefak blok*) |
| **VRAM Compressed (S3TC/BC + ETC2/ASTC)** | Kecil *(namun **membesar** bila kedua format desktop+mobile diaktifkan!)* | **Rendah (4–6× lebih hemat)** | Tekstur **3D** (Bumi/stasiun) |

- **Jebakan Utama Aset AI:** Gambar AI mentah biasanya berukuran **1024×1024** atau **2048×2048 PNG**. Jika langsung diimpor (bahkan dengan *Lossy WebP*), saat *startup* browser mendekode semua tekstur ke RGBA mentah—cepat menghabiskan batas **< 300–500 MB RAM mobile** (iOS langsung menutup tab tanpa pesan error!) dan memicu penolakan **< 2 GB** di Playgama (`1.3.3`).
- **Solusi Pipeline:** **Downscale** aset AI ke resolusi piksel akhir/virtual game sebelum diimpor, gabungkan ke *sprite atlas* (maks. **2048 px** di mobile), gunakan **Lossy WebP** untuk 2D/UI, dan **VRAM Compressed** selektif untuk tekstur 3D (pantau ukuran `.pck` jika mengaktifkan S3TC + ETC2 sekaligus).

### D. Audio di Web (`Sample` vs `Stream`, Format OGG/MP3 vs WAV)
- **Jebakan Kritis untuk *Star-Siphon*:** Sejak Godot 4.3, ekspor Web *single-threaded* secara default menggunakan mode playback **`Sample`** (`audio/general/default_playback_type.web = sample`) untuk mencegah audio *crackling/stuttering* akibat *frame drop*. **Konsekuensi:** **Efek Audio Bus (Reverb, EQ, *low-pass filter*) dan audio prosedural TIDAK berfungsi dalam mode `Sample`!**
  - *Dampak langsung ke GDD:* Efek ***low-pass filter* pada Beat 2 ("The Vacuum Silence")** di [gdd-v1.md](file:///c:/Godot/Prototype%20Save%20Planet/Star-Siphon/docs/GDD/gdd-v1.md) **tidak akan bekerja** di Web mode `Sample` — ganti dengan *fade/volume dip* + aset SFX *filtered* terpisah (file `.ogg`/`.mp3`) di versi Web!
- **Format:** Gunakan **OGG atau MP3** untuk BGM & SFX agar sesuai aturan Playgama `3.3.2` (tidak menerima sintesis Web Audio prosedural) sekaligus menjaga `.pck` tetap kecil; hindari WAV panjang tidak terkompresi.

### E. Waktu Muat (*Loading Time*)
- CrazyGames dan Playgama sama-sama menargetkan **< 5–10 detik** ke *frame* interaktif pertama. Pisahkan *scene* awal (Babak 1 / UI ringan) dari aset babak lanjut/musik tambahan agar `game_ready` / `gameplayStart()` tercapai secepat mungkin.

---

## 5. Cek Aturan Eksklusivitas & Demo Steamworks / Next Fest

### Fakta Resmi (`partner.steamgames.com`)
*Sumber: [Steam Next Fest Documentation](https://partner.steamgames.com/doc/marketing/upcoming_events/nextfest) & *Steamworks SDK Access Agreement*.*

- **Apakah prototipe/demo web gratis di Playgama atau CrazyGames melanggar aturan Steamworks?** **TIDAK.**
  - Perjanjian *Steamworks SDK Access* memuat prinsip **No Exclusivity** — developer bebas menerbitkan produk serupa atau versi lain di platform lain.
  - Dokumentasi resmi **Steam Next Fest** menyatakan secara eksplisit bahwa ***"there are no requirements regarding exclusivity, newness, or length of a demo."*** Syarat Next Fest adalah: game belum rilis penuh, halaman toko dasar sudah publik, demo dapat dimainkan sebelum festival dimulai, tidak boleh rilis penuh sebelum festival berakhir, dan tiap judul hanya boleh ikut **1× Next Fest**.
- **Catatan Kepatuhan Penting Saat Porting dari Web ke Steam:**
  - Versi Steam (baik **Demo** maupun **Full Game**) **wajib bersih** dari SDK iklan web pihak ketiga, *interstitial/rewarded ads*, *banner*, dan mekanisme *ad-gating* (tidak sejalan dengan model distribusi Steam).
  - Pastikan halaman toko Steam mencantumkan *disclosure* **Pre-Generated AI Content** secara jujur jika masih ada aset AI di build atau materi toko.

---

## Rekomendasi Praktis untuk *Star-Siphon* (Urutan Eksekusi)

1. **Perlakukan Web sebagai Lab Validasi + Bonus Modal (Bukan Satu-satunya Jaminan $100):** Targetkan satu *vertical slice* sangat padat (1 loop tambang → tembak *Orbital Beam* → 3–4 *upgrade* cepat, *playtime* 10–15+ menit) di **Playgama** (lewat *Qualification* langsung aktif iklan 50% share) **dan** **CrazyGames** (*Basic Launch* → ukur KPI). Jika butuh kepastian modal lebih cepat tanpa risiko *payout threshold* €100/$100 yang lama cair, pertimbangkan juga *open test* / *tip jar* itch.io sebagai pelengkap.
2. **Standarkan Arsitektur Lintas Portal Sejak Awal:** Pisahkan `SaveAdapter` (Bridge Storage vs CG Data Module vs Steam/local `user://`), `AdAdapter` (no-op di Steam), dan `AudioCue` (hindari mengandalkan *bus effects* di Web `Sample` mode; gunakan `.ogg`/`.mp3` asli, bukan *synth beep*).
3. **Pangkas Beban Aset 2.5D Sejak Hari Pertama:** *Downscale* semua aset AI ke ukuran piksel virtual, pakai *atlas* ≤ 2048 px, uji ukuran **Brotli**, **Gzip**, dan puncak memori (< 500 MB mobile, < 2 GB Playgama) serta **uji jendela 1:1 dan kontrol sentuh** sebelum *submit*.
4. **Rencanakan Jalur Keluar dari Risiko AI di Steam:** Untuk versi web awal, *post-processing* konsisten (*pixelation + palette quantization + UI kustom non-emoji*) cukup untuk lolos moderasi Playgama (`4.3`) dan menarik di CrazyGames. Sebelum meluncurkan versi **Steam berbayar ($4,99)**, alokasikan sebagian modal untuk memoles/melukis ulang *key art* (Capsule, UI utama, rig & kristal) agar mengurangi stigma ulasan sekaligus memperkuat hak cipta—dan ingat peringatan benturan nama **`Star Siphon`** dari [market-research-steam-itch.md](file:///c:/Godot/Prototype%20Save%20Planet/Star-Siphon/docs/research/market-research-steam-itch.md) sebelum membeli halaman *Steam Direct*.

---

## Daftar Sumber Utama

- **CrazyGames:** [Developer Portal](https://developer.crazygames.com/) · [Documentation Hub](https://docs.crazygames.com/)
- **Playgama (Live Wiki via MCP):** [Game Requirements](https://wiki.playgama.com/playgama/game-requirements.md) · [Technical (1.x)](https://wiki.playgama.com/playgama/game-requirements/technical-requirements.md) · [Ads & Payments (2.x)](https://wiki.playgama.com/playgama/game-requirements/advertising-requirements.md) · [UX (3.x)](https://wiki.playgama.com/playgama/game-requirements/user-experience-requirements.md) · [Content & AI (4.x)](https://wiki.playgama.com/playgama/game-requirements/content-requirements.md) · [Platform-Specific](https://wiki.playgama.com/playgama/game-requirements/platform-specific-requirements.md) · [Bridge SDK API](https://wiki.playgama.com/playgama/bridge-sdk/api.md) · [Bridge SDK Setup (Godot 4)](https://wiki.playgama.com/playgama/bridge-sdk/setup.md) · [Godot 4 Release Repo](https://github.com/playgama/bridge-godot-4/releases) · [Performance Guide](https://wiki.playgama.com/playgama/guides/performance-and-optimization.md) · [Monetization Guide](https://wiki.playgama.com/playgama/guides/monetization/best-practices.md) · [Payments FAQ](https://wiki.playgama.com/faq/payments) · [Developer Terms](https://developer.playgama.com/terms)
- **Steam / Valve:** [AI Content Disclosure Announcement (Jan 2024)](https://store.steampowered.com/news/group/4145017/view/3862463747997849618) · [Steam Next Fest Docs](https://partner.steamgames.com/doc/marketing/upcoming_events/nextfest)
- **itch.io:** [Quality Guidelines & AI Disclosure](https://itch.io/docs/creators/quality-guidelines#ai-disclosure)
- **Hak Cipta (AS):** [U.S. Copyright Office — Part 2: Copyrightability (Jan 2025 PDF)](https://www.copyright.gov/ai/Copyright-and-Artificial-Intelligence-Part-2-Copyrightability-Report.pdf)
- **Studi Pasar Pihak Ketiga:** [Totally Human Media — Steam GenAI Count](https://totallyhuman.io/articles/the-new-surprising-number-of-steam-games-that-use-genai) · [Totally Human Media — $660M Est. Revenue](https://totallyhuman.io/articles/games-with-ai-disclosures-have-grossed-an-estimated-660m-on-steam) · [Game Oracle — Review Impact Study](https://www.game-oracle.com/blog/ai-update-2)
- **Godot 4:** [Exporting for the Web](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_the_web.html) · [Importing Images](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_images.html) · [Exporting Projects](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html)
