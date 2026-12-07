# 0.19.0-rc.5 — Floating Launcher & Universal Template

- Replaces the fixed restore text button with a draggable, logo-synchronized floating launcher.
- Supports mouse/touch, gesture threshold, focus-loss cancellation and non-pointer activation.
- Keeps desired position through temporary viewport shrinking; clamps the visible position to the surface.
- Enables official branding by default when supported; explicit custom logos and opt-out remain available.
- Cancels gestures on visibility/restore changes and clears launcher/brand references at teardown.
- Rebuilds all five generated library artifacts and updates the reusable starter and documentation.
- Adds six integrated launcher regression groups to the existing Lua compatibility model.
- Native Luau, actual Roblox rendering and device/runtime checks remain outstanding.

# 0.19.0-rc.3 — Branding

- Preserve rc.2 Obsidian layout and component API.
- Default title KRYNOX UI; optional official PNG and native fallback.
- Add SetLogo/GetLogo and opt-in ResolveBrandLogo.
- Align title within the 48px header.

# 0.19.0-rc.2 — audited Obsidian template

- Guard disabled pointer/keyboard input and hidden search results.
- Improve responsive section layout, clipping, compact pagination and resize grip.
- Add numeric stepper, dynamic disabled dropdown options, runtime column controls, tab descriptions and status notifications.
- Add reproducible standalone builds and compatibility/mock tests.
- Runtime rendering and native Luau validation remain pending.

# 0.19.0-rc.1 — Obsidian V8 renderer

- Compact 800 × 490 shell, Racing Red theme, image icons, flat controls, responsive two-column sections.
- Status footer and optional navigation shortcuts.
- Fixed segmented indicator layout participation and slider readout spacing.
- Added reusable starter template and gallery.

# 0.18.1-rc.1 · Black & Crimson redesign

- Reworked header, navigation, control styling and theme.
- Added responsive two-column layout and empty-workspace diagnostic.
- Added OnDestroy/OnUnloaded lifecycle subscriptions.
- Fixed dropdown Select All closure ordering.
- Added dashboard example and runtime smoke test.
- Rebuilt modular source and both distribution formats; runtime verification remains outstanding.

# 0.18.0-rc.1 · 7 Desember 2026

Kandidat ini melanjutkan baseline 0.17.0-rc.1 dengan peningkatan runtime parenting, command workflow, advanced controls, konfigurasi, dan semantic theme tokens.

- **Executor GUI parenting.** `Parent` eksplisit diprioritaskan. `ParentMode` mendukung `Auto`, `PlayerGui`, `ProtectedGui`, `GetHui`, dan `CoreGui`. Pemilihan parent diuji melalui assignment ScreenGui yang terlindungi, dengan laporan kandidat, kegagalan, fallback, dan parent terpilih. ID jendela yang stabil juga didaftarkan pada environment bersama bila tersedia.
- **Command Palette.** Registry command terpisah dari pencarian tab, fuzzy matching, kategori, deskripsi, ikon, shortcut display, disabled state, navigasi keyboard, recent commands, dan callback execution. `Ctrl+Shift+P` membuka palette; `Ctrl+K` tetap membuka pencarian kontrol.
- **Dropdown.** Searchable, always-visible search, threshold, fuzzy matching, label opsi, disabled options, maximum visible items, select all, dan clear selection. `AddSearchableDropdown` sekarang mengaktifkan pencarian secara eksplisit.
- **Segmented Control.** Implementasi khusus dengan active indicator animasi, opsi berlabel/ikon, disabled options, scrolling horizontal, state API, dan callback. RadioGroup tetap terpisah.
- **DataTable.** Sorting per kolom, pencarian, pagination, selection tunggal/multi, loading state, custom cell formatter, dan dynamic row updates.
- **Configuration Manager.** Ditambahkan export/import profile JSON, duplicate, dan autoload query. ConfigPanel menampilkan CRUD, rename, duplicate, autoload, import/export, serta overwrite protection.
- **Theme system.** Semantic color tokens mencakup surface, border, divider, text secondary, interaction, dan status colors. Theme Manager menyediakan live color editing, JSON import/export, preset, dan reset.
- **Lifecycle.** Command palette ditutup saat dialog, pencarian, minimize, hide, atau destroy. Registry dan callbacks dibersihkan saat jendela dihancurkan.
- **Capability reporting.** `GetCapabilities()` menampilkan status Complete, Partial, Experimental, dan Unavailable agar fitur yang belum diuji tidak diklaim selesai.

## Kompatibilitas

API lama dipertahankan. `AddSegmentedControl` kini memiliki implementasi khusus; kode yang sebelumnya mengandalkan perilaku RadioGroup tetap dapat menggunakan `AddRadioGroup` atau `AddRadio`. `OpenCommandPalette` tidak lagi alias ke `OpenSearch`.

# 0.17.0-rc.1 · 7 Desember 2026

Kandidat ini berasal dari paket kode 0.14.0 Keybind List yang dilampirkan.

- **Navigasi.** AddTabSection membuat grup sidebar. Tab mendukung badge, deskripsi, filter, callback, visibility dan penghapusan. Window mendapat ID, fokus, maximize, logo, menu aksi, serta blur opsional.
- **Input.** Toggle dapat memiliki binding. MouseButton1–3 dapat direkam. Kebijakan konflik tersedia per jendela. Mode Hold melepaskan state ketika dinonaktifkan. Baris overlay yang masih terdaftar dipakai kembali.
- **Notifikasi.** Tiap jendela memiliki antrean, tiga slot, tombol tindakan dan dismissal. Durasi dimulai saat pesan terlihat.
- **Konfigurasi.** Tersedia profil default, pemilihan autoload, rename pada adapter yang mendukung, dan penyimpanan memori. Schema 1 lama dapat dibaca. Warna, transparansi, binding mouse, nilai kosong, dan tema lokal dapat disimpan.
- **Komponen.** Ada RichText, SearchBar dan LoadingIndicator. PlayerList, Grid, dependency, penutupan rainbow, penggantian tema pada kontrol dinamis, dan penyalinan data tabel diperbaiki.
- **Distribusi.** Tersedia bundle Luau, model ModuleScript lokal, template, contoh dan runner regresi. Laporan uji membedakan simulasi dengan runtime target.

## Migrasi dari 0.14.0

| Pemakaian lama | Penyesuaian |
|---|---|
| `w:AddTabSection({Name="Umum"}):AddSection("Opsi")` | Untuk satu halaman gunakan `w:AddTab({Name="Umum"}):AddSection("Opsi")`. Untuk grup gunakan `group=w:AddTabSection("Umum")`, lalu `group:AddTab({Name="Utama"})`. |
| `w:Close()` diikuti pemeriksaan visibilitas pada frame yang sama | Close memakai transisi. Gunakan `w:Hide()` untuk perubahan sinkron. `w:Destroy()` membongkar jendela. |
| `ui:Notify(config)` untuk mengganti pesan lama | Pegang handle pesan lama dan panggil `notice:Dismiss()` untuk menggantinya. `w:Notify` memilih jendela secara eksplisit. |
| Banyak kontrol dengan tombol yang sama | Default Allow mempertahankan perilaku lama. Gunakan Reject bila satu tombol perlu dimiliki satu kontrol. |
| GUI tunggal yang dibuat ulang | Tentukan Id yang stabil pada konstruktor. Jendela tanpa Id tetap dapat hidup berdampingan. |
| Template lama dengan loader URL | Starter baru mengembalikan fungsi yang menerima objek library dan mengembalikan handle aplikasi. Contoh lengkap ada di README. |
| Tema default lama | Default baru adalah Krynox. Preset Dark tetap tersedia secara eksplisit. |
