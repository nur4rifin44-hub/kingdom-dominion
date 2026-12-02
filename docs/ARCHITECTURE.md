# Technical Architecture

## Keputusan awal
- Engine: Godot 4.x.
- Bahasa: GDScript.
- Rendering awal: Compatibility renderer untuk cakupan perangkat Android yang luas.
- Gameplay MVP: offline-first.
- Penyimpanan MVP: JSON lokal melalui `user://`.
- Backend masa depan: Nakama.
- Database masa depan: PostgreSQL.
- Repository dan CI: GitHub + GitHub Actions.

## Modul client
- Core: lifecycle, konfigurasi, event bus.
- World: kamera, grid isometric, tile selection.
- Building: definisi bangunan, placement, upgrade, construction timer.
- Economy: saldo, produksi, kapasitas, transaksi.
- Troops: definisi unit, training queue, army capacity.
- Combat: battle state, targeting, movement, damage, result.
- Save: schema version, serialization, migration.
- UI: HUD, build menu, building panel, battle HUD.

## Prinsip data
Definisi bangunan dan unit harus dipisahkan dari scene dan logic. Gunakan Resource atau JSON terstruktur untuk statistik. Semua transaksi ekonomi melewati satu EconomyService agar biaya dan reward konsisten.

## Isometric grid
Konversi koordinat grid ke layar:
screen_x = origin_x + (grid_x - grid_y) * tile_width / 2
screen_y = origin_y + (grid_x + grid_y) * tile_height / 2

Simpan posisi bangunan sebagai koordinat grid, bukan posisi pixel. Ini membuat layout konsisten pada berbagai resolusi.

## Save data
Simpan schema_version, player resources, buildings, upgrades, and progression. Tulis file sementara lalu ganti file utama untuk mengurangi risiko save rusak. Validasi data ketika load.

## Backend masa depan
Client tidak boleh menentukan saldo, reward, waktu upgrade, atau hasil PvP secara final. Server memvalidasi command, waktu, kepemilikan, biaya, dan hasil. Nakama menjadi lapisan multiplayer; PostgreSQL menjadi penyimpanan persisten sesuai desain deployment.

## Keamanan
- Jangan menyimpan secret server di client.
- Validasi semua pembelian dan reward di server.
- Terapkan rate limiting dan idempotency untuk transaksi.
- Catat audit ekonomi.
- Lindungi autentikasi dan data pribadi.
- Replay kompetitif harus dapat diverifikasi server.

## Kualitas dan performa
Target desain: 60 FPS pada perangkat sasaran yang memadai; fallback minimal 30 FPS. Uji perangkat nyata, ukuran memori, panas, baterai, waktu loading, dan ukuran paket. Hindari menetapkan angka performa sebagai klaim sebelum pengukuran.
