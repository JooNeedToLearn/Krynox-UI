> Core API reference from the previous release; see [OBSIDIAN_V8_AUDIT.md](OBSIDIAN_V8_AUDIT.md) for current visual defaults and additions.

# Komponen dan kepemilikan state

Gunakan kontrol nilai untuk data yang akan dibaca, diubah, atau disimpan. Gunakan tombol untuk tindakan sesaat. Beri setiap kontrol yang perlu ditemukan kembali sebuah `Flag` unik per jendela. API menerima `Name` atau `Title`, serta `Description` atau `Content`. Saat kedua bentuk diberikan, `Title` dan `Content` memiliki prioritas.

| Kebutuhan | Konstruktor di Section | Contoh pengaturan atau pembaruan |
|---|---|---|
| Tindakan | CreateButton, CreateCopyButton | `s:CreateButton({Name="Simpan", Callback=function() manager:SaveDefault() end})` |
| Boolean | CreateToggle, CreateCheckbox | `s:CreateToggle({Name="Mode baca", Default=false, Keybind="R"})` |
| Angka | CreateNumberInput, CreateSlider | `s:CreateSlider({Name="Volume", Min=0, Max=1, Step=0.05, Default=0.5})` |
| Rentang | CreateRangeSlider | `s:CreateRangeSlider({Name="Rentang", Min=0, Max=24, Default={8,17}})` |
| Pilihan | CreateDropdown, CreateMultiDropdown, CreateRadioGroup | `s:CreateDropdown({Name="Tema", Options={"Gelap","Terang"}, Default="Gelap"})` |
| Teks | CreateInput, CreateTextArea, CreateSearchBar | `s:CreateSearchBar({Name="Cari tab", Callback=function(q) w:FilterTabs(q) end})` |
| Pintasan dan warna | CreateKeybind, CreateColorPicker | `s:CreateKeybind({Name="Pratinjau", Default="MouseButton2", Mode="Hold"})` |
| Teks tampilan | CreateLabel, CreateParagraph, CreateRichText, CreateCode | `s:CreateRichText({Name="Status", Text="<b>Siap</b>"})` |
| Informasi | CreateCard, CreateStat, CreateTag, CreateProgressBar, CreateLoadingIndicator | `s:CreateLoadingIndicator({Name="Memuat", Default=false}):SetValue(true)` |
| Data | CreateTable, CreatePlayerList | `s:CreateTable({Name="Hasil", Columns={"Nama","Nilai"}, Rows={{"A",90}}})` |
| Media | CreateImage, CreateVideo, CreateViewport | `s:CreateViewport({Name="Pratinjau", Model=model})` menerima Model atau BasePart yang bisa diklon. |
| Bantuan | CreateTooltip, CreateInfoIcon, CreateContextMenu | `s:CreateTooltip({Name="Bantuan", Text="Pilih satu opsi."})` |
| Susunan | CreateDivider, CreateSpacer, CreateGroupbox, CreateHStack, CreateVStack, CreateGrid, CreateTabbox | `local grid=s:CreateGrid({Columns=2}); grid:AddCard({Title="Ringkasan"})` |

Nama lama dengan awalan `Add` tetap dapat digunakan. Daftar alias dan metode khusus seperti `SetRows`, `SetOptions`, `SetImage`, `SetModel`, `GetCode` dan `SetDelta` tercantum di API.md. Gunakan `SetVisible`, `SetEnabled`, `SetDescription`, `IsVisible`, `IsEnabled`, dan `Destroy` untuk handle yang dikembalikan oleh konstruktor Section. `IsVisible()` membaca status baris milik kontrol. Tab atau leluhurnya dapat sedang tersembunyi. `IsEnabled()` memperhitungkan status section induk.

## Callback nilai

```lua
local choice = s:CreateMultiDropdown({Name="Kolom", Options={"Nama","Tanggal"}, Flag="columns"})
local link = choice:OnChanged(function(values) print(table.concat(values, ", ")) end)
choice:SetValue({"Tanggal"})
choice:SetOptions({"Nama"})
link:Disconnect()
choice:Destroy()
```

Pada kontrol nilai standar, callback dipanggil ketika nilai baru berbeda. Slider menyesuaikan nilai ke rentang dan langkah. MultiDropdown mengembalikan pilihan menurut urutan opsi. Mode `Hold` mengirim pelepasan saat tombol dilepas, fokus hilang, atau kontrol dinonaktifkan. `Callback` pada Keybind mengamati perubahan tombol yang ditetapkan. Untuk menjalankan tindakan, gunakan `OnPressed`, `OnReleased`, atau `ActivationCallback`.

## Toggle dan Keybind List

```lua
local read = s:CreateToggle({Name="Mode baca", Default=true})
local key = read:AttachKeybind({Default="R", Mode="Toggle"})
local overlay = w:CreateKeybindList({Key="K", OnlyActive=true, Position="TopRight"})
read:SetValue(false)
assert(not key:IsActive())
overlay:SetPosition("BottomLeft")
```

`AttachKeybind` menerima Toggle atau Hold. Tekan baris keybind untuk merekam keyboard atau salah satu dari tiga tombol mouse. Escape membatalkan perekaman. `ConflictPolicy="Reject"` menolak konflik di jendela itu. Kebijakan lama `Allow` tetap menjadi default. Hotkey jendela dan overlay diproses lebih dahulu. Menghapus toggle sekaligus melepas binding dan langganannya.

## Notifikasi

```lua
local notice = w:Notify({
    Type="Success", Title="Profil tersimpan", Content="Preferensi siap digunakan.", Duration=4,
    Actions={{Title="Pusatkan jendela", Callback=function() w:Center() end}},
})
-- notice:Dismiss() juga dapat membatalkan pesan yang masih menunggu.
```

Tiga pesan dapat tampil bersamaan per jendela. Pesan keempat menunggu slot. Durasi dihitung mulai saat kartu ditampilkan. Durasi nol mempertahankan kartu sampai ditutup. Jenis pesan tersedia untuk Info, Success, Warning, Error, dan Custom. Gunakan `Icon` untuk simbol khusus dan `w:SetNotificationPosition("BottomRight")` untuk keempat sudut. Seluruh antrean memiliki satu posisi per jendela.

## 0.18.0 advanced controls

### Searchable Dropdown

```lua
local mode = Section:AddSearchableDropdown({
    Title = "Mode",
    Options = {"Safe", "Fast", "Experimental"},
    Default = "Safe",
    SearchAlwaysVisible = true,
    FuzzySearch = true,
    SearchThreshold = 4,
    MaxVisibleItems = 8,
    OptionLabels = {Experimental = "Experimental (unstable)"},
    DisabledOptions = {"Experimental"},
})
```

`Searchable` defaults to true for `AddDropdown`; set it false to disable the search field. Search becomes visible at eight options by default. `SearchAlwaysVisible` forces the field to remain visible. `FuzzySearch` enables subsequence matching. `MaxVisibleItems` controls page size (1–20). `OptionLabels` maps option values to display labels. `DisabledOptions` accepts an array or a lookup map. Disabled values are skipped by popup selection and rejected by `SetValue`.

Multi dropdowns add `Select all` and `Clear` actions. Select all applies to the currently filtered result set and skips disabled options.

### Segmented Control

```lua
local mode = Section:AddSegmentedControl({
    Title = "Mode",
    Default = "safe",
    Options = {
        {Value = "safe", Label = "Safe", Icon = "shield"},
        {Value = "fast", Label = "Fast", Icon = "zap"},
        {Value = "locked", Label = "Locked", Disabled = true},
    },
    Callback = function(value) print(value) end,
})
```

This is a distinct component, not a RadioGroup alias. It uses a horizontal scrolling track, animated active indicator, optional icons, disabled entries, and a state API. Options may be strings or descriptors containing `Value`, `Label`, `Icon`, and `Disabled`. At least one option must remain enabled.

### DataTable

```lua
local tableView = Section:AddDataTable({
    Title = "Players",
    Columns = {
        {Name = "Player", Key = "player", Width = 2},
        {Name = "Score", Key = "score", Sortable = true},
    },
    Rows = {{"Aster", 120}, {"Mira", 95}},
    PageSize = 10,
    Selectable = true,
    MultiSelect = false,
    Callback = function(selectedRows, sourceIndex, rowValues) end,
})
tableView:SetSort("Score", false)
tableView:SetSearch("aster")
```

DataTable supports sorting, case-insensitive search, pagination, optional single/multi row selection, loading state, and a cell formatter that returns display text. It redraws the visible page when data or sorting changes; it does not yet virtualize very large data sets or diff individual cell instances.

### Command Palette

Command Palette is a window-level system rather than a Section component. Register commands with `Window:RegisterCommand`, then open with `Window:OpenCommandPalette()`. It supports fuzzy search, recent commands, category/description display, keyboard selection, and enabled-state validation. `Ctrl+Shift+P` is the default shortcut. See `API.md` for the command schema and methods.

### Configuration and Theme panels

`Window:CreateConfigPanel(section, manager)` builds a profile workflow around the existing ConfigManager. It includes Save, Load, Delete, Rename, Duplicate, autoload, default profile, and JSON import/export. Overwrite must be explicitly enabled in the panel before replacing an existing profile through duplicate/import or Save.

`Window:CreateThemeManager(section)` builds a live color editor with preset selection and JSON import/export. It currently exposes five live color pickers; all semantic color tokens can be round-tripped through the JSON editor.
