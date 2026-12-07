> Historical baseline documentation. For the 0.19.0-rc.1 release see [OBSIDIAN_V8_AUDIT.md](OBSIDIAN_V8_AUDIT.md).

> **Catatan versi:** dokumen ini merupakan audit historis 0.14.0 → 0.17.0-rc.1. Untuk audit 0.18.0-rc.1 gunakan [`AUDIT_REPORT.md`](AUDIT_REPORT.md); untuk revisi terbaru lihat [`REDESIGN_AUDIT.md`](REDESIGN_AUDIT.md).

# Audit KrynoxUI 0.14.0 → 0.17.0-rc.1

Baseline adalah ZIP KeybindList yang dilampirkan. Arsip memuat 54 file, termasuk snapshot lama, unit sumber, bundle, contoh, template, pengujian, dan dokumentasi. Arsip pembanding memuat 401 file pada 13 direktori library. SOURCE_INVENTORY.tsv mencatat ukuran dan SHA-256 setiap file serta jumlah baris yang bisa dibaca sebagai teks. Inventaris otomatis membuktikan cakupan file. Temuan perilaku di bawah berasal dari penelusuran implementasi dan pengujian jalur yang relevan. Library referensi tidak dijalankan.

## Perbandingan versi dan arsitektur

Delapan unit 00–07 di backup berbeda dari unit bernama sama pada baseline. Unit daftar keybind dan return akhir hadir sesudah backup. Pada arsip 0.14.0, runner bawaan melaporkan seluruh pemeriksaan source lulus. Pemeriksaan tersebut mengandalkan pola teks dan parser Lua 5.4 dengan normalisasi sintaks. Dua kegagalan pembuatan komponen dan satu kegagalan dependency masih dapat ditelusuri di source.

Kandidat mempertahankan state per window dan factory kontrol dari baseline. Nilai, fokus, daftar binding dan flag tetap dimiliki oleh jendela. Navigasi mengelola grup sidebar secara terpisah dari halaman. Scheduler notifikasi dan koneksi input mengikuti pemiliknya. Tema, profil, dan adapter dipisah dalam unit tersendiri. Build menggabungkan unit dalam satu lingkup. Source bundel, file distribusi, dan ModuleScript dalam model diperiksa agar identik.

## Inventaris fitur dan hasil

Status **Complete** di sini berarti kontrak yang disebutkan memiliki implementasi dan bukti uji yang tercantum. Status visual dan platform tetap mengikuti TESTING.md.

| Fitur | Baseline | Kandidat dan bukti |
|---|---|---|
| Jendela, judul, subtitle, drag, resize, minimize, posisi, center | Partial | Layout, posisi, breakpoint, dan ukuran pulih tersedia. Maximize, logo, menu header, fokus multi-window, ID dan blur opsional ditambahkan. Drag fisik dan tampilan perangkat masih perlu uji klien. |
| Tab, section, sidebar, indikator, scroll | Needs Improvement | Grup tab memiliki header dan koleksi anak. Ada badge, deskripsi, filter, callback seleksi, hide dan destroy. Skenario nav memeriksa fallback saat tab aktif disembunyikan. |
| AddTabSection | Broken | Sebelumnya meneruskan langsung ke AddTab. Sekarang membuat grup yang dapat memuat banyak tab. Migrasi tercantum dalam changelog. |
| Tombol, checkbox, toggle, input, slider dan range | Complete / Needs Improvement | Kontrak nilai dipertahankan. Switch menampilkan track dan thumb. Bounce benar-benar dipasang saat diaktifkan. Uji kontrol mencakup state, callback yang relevan, hide, disable, dan destroy. |
| Dropdown dan multi-select | Complete | Perubahan opsi menormalkan pilihan. Popup dapat dibuka, nilai multi disalin dan diurutkan sesuai opsi. Drag pilihan secara fisik masih perlu uji klien. |
| ColorPicker, alpha, rainbow | Needs Improvement | Perbaikan teardown saat rainbow aktif. Uji mencakup popup, warna, alpha, dan penghancuran. |
| Dependency All/Any | Broken | Handle kontrol standar tidak membawa window, meski pemeriksaan dependency mewajibkannya. Sekarang owner tersedia dan langganan dilepas saat teardown. |
| Grid, stack, groupbox, tabbox | Broken / Partial | Grid mengakses handle sebelum deklarasi lokal. Koneksi kini disimpan saat layout dibuat. Pengujian mencakup pembuatan grid, nesting, dock dan pop-out. |
| PlayerList | Broken | Refresh dan GetSelected merujuk ke section di luar scope. Owner diperbaiki. Pemain yang meninggalkan sesi dihapus tanpa menunggu pembaruan daftar berikutnya. |
| Keyboard Press/Toggle/Hold/Always | Partial | Empat mode dipertahankan. Rebinding memakai validasi yang sama dengan SetValue. Hold dilepas saat fokus atau status kontrol berubah. |
| Mouse binding, konflik, toggle terhubung | Missing | Tiga tombol mouse, kebijakan Allow/Reject, AttachKeybind dan sinkronisasi dua arah. Import dapat mempertukarkan dua binding setelah validasi seluruh peta. |
| Keybind List | Needs Improvement | Baris digunakan kembali menurut identitas binding. OnlyActive, key, visibility, judul, posisi, margin dan batas baris tersedia. Raw input perangkat belum diuji. |
| Notifikasi | Broken untuk pesan bersamaan | Sebelumnya satu kartu dan satu timer per jendela. Sekarang tiga kartu aktif, antrean FIFO, tipe, ikon, aksi, progress, posisi dan pembatalan independen. |
| Tema, warna komponen, transparansi, animasi | Partial | Tema global/lokal, override gaya, registrasi preset, aksen, persistensi tema lokal, kontrol animasi dan penghentian tween diuji. Kesetaraan visual dengan library acuan belum dinilai pada renderer nyata. |
| Profil Save/Load/List/Delete, ekspor/impor | Partial | Validasi schema dan bentuk payload, flag tak dikenal, serialisasi nilai kosong dan tombol mouse diuji. Kesalahan dilaporkan melalui hasil operasi. |
| Default, autoload dan rename | Missing | Manager mendukung ketiganya. Rename atomik tersedia dalam memori dan pada adapter yang menyediakan Rename. Adapter file bawaan tidak memiliki operasi rename atomik. |
| Teks, paragraf, tag, divider, spacer, code, stat, card, table | Complete / Needs Improvement | Factory lama dipertahankan. Getter tabel menyalin setiap baris. RichText dan SearchBar dengan pembaruan langsung ditambahkan. |
| Progress dan loading | Partial | Progress bernilai angka dilengkapi indikator aktivitas tanpa persentase. Callback pembaruan dan penghentian saat tersembunyi diuji. |
| Media, video, viewport | Partial | Pembuatan kelas, update properti media dan kamera diuji. Dekode video, hak akses aset dan rendering model memerlukan klien sungguhan. |
| Dialog, tooltip, context menu, info icon, watermark, search | Partial | Overlay tetap dimiliki jendela. Pencarian menemukan tab dan kontrol. Watermark punya pengaturan visibility. Dialog dan input fokus dapat diperiksa dalam uji klien. |
| Filesystem, clipboard, parent, Potassium | Partial | Adapter opsional lama dipertahankan dan kegagalan adapter dapat dilaporkan. Parent default PlayerGui. Protected GUI dan deteksi parent berhak istimewa tidak diimplementasikan. Potassium NOT TESTED. |
| Date/time picker | Missing | Tidak ditambahkan. Template pengaturan ini tidak mempunyai alur yang memerlukan input tanggal atau waktu. |
| Dokumentasi dan pengujian | Needs Improvement | Starter terpisah, delapan contoh, inventaris sumber, kompilasi Luau dan regresi perilaku pada Lune. Status renderer dan runtime target dicatat dalam TESTING.md. |

## Acuan desain dan implementasi

| Referensi | Titik pemeriksaan pada snapshot | Keputusan |
|---|---|---|
| Obsidian | Library.lua / BaseAddons:AddKeyPicker dan KeyPicker:Update, pencarian groupbox | Pisahkan binding dan nilai toggle, lalu sinkronkan aksi dan tampilan. Gunakan hierarki panel, judul dan kontrol dengan jarak konsisten. |
| WindUI | src/components/Notification.lua / New dan Close, direktori elements dan window | Kartu notifikasi memiliki handle, aksi dan masa tampil sendiri. Gunakan ini sebagai pembanding kelengkapan interaksi. |
| NextUI | source.lua / CreateKeybindList, docs.html, example.lua | OnlyActive, shortcut overlay, sudut penempatan, dan perubahan daftar dari binding. |
| Fluent-Renewed | Src/Themes/GitHub Dark Default.luau, Src/Components/Notification.luau | Pisahkan peran warna sebelum mengubah preset. Beri perbedaan permukaan jendela, kontrol, teks dan fokus. |
| Linoria | addons/SaveManager.lua / LoadAutoloadConfig | Profil diberi nama, pilihan autoload disimpan, dan pemuatan dilakukan saat flag sudah terdaftar. |
| Rayfield | source.lua / RayfieldLibrary:Notify | Pertahankan tindakan dan durasi sebagai bagian dari kontrak notifikasi. |
| Starlight | Source.lua / CreateTabSection, TabSection:CreateTab dan Destroy | Grup navigasi memiliki koleksi anak dan siklus hidup sendiri. |

Dokumentasi publik yang diperiksa: [NextUI](https://diser.me/nextui/), [Keybind List](https://diser.me/nextui/#keybindlist), [WindUI](https://github.com/Footagesus/WindUI), [Roblox UI](https://create.roblox.com/docs/building-and-visuals/ui), [Potassium](https://docs.potassium.pro/).

## Cakupan arsip referensi

| Direktori | File | Lua/Luau | Baris Lua/Luau |
|---|---:|---:|---:|
| Fluent | 74 | 59 | 7,966 |
| Fluent-Krita | 2 | 2 | 7,058 |
| Fluent-Renewed | 135 | 116 | 67,212 |
| Kavo-UI-Library | 1 | 1 | 2,648 |
| LinoriaLib | 7 | 4 | 4,616 |
| Maclib | 6 | 3 | 1,284 |
| NextUI | 4 | 3 | 10,002 |
| Obsidian | 22 | 7 | 21,453 |
| Orion | 4 | 0 | 0 |
| Rayfield | 27 | 5 | 6,196 |
| Starlight-Interface-Suite | 16 | 8 | 11,997 |
| WindUI | 101 | 73 | 58,165 |
| ZyronX-UI | 2 | 2 | 1,470 |
