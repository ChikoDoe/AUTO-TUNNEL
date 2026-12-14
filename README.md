# AUTO-TUNNEL

Skrip instalasi ulang otomatis koneksi **SSTP VPN** berbasis `sstp-client` dan `pppd` yang dijalankan sebagai `systemd` service (`sstp-tunnel-stb.service`) di Linux / Armbian STB (cocok untuk server/perangkat di balik CGNAT).

## Fitur
- Membersihkan konfigurasi SSTP, kredensial lama pada `/etc/ppp/chap-secrets`, dan proses `sstpc` yang masih berjalan sebelum instalasi ulang.
- Menginstal paket `sstp-client` dan `ppp` secara otomatis.
- Membuat konfigurasi peer PPP (`/etc/ppp/peers/tunnel-stb`) dengan auto-reconnect (`persist`, `maxfail 0`, `holdoff 10`) dan `nodefaultroute` agar *default gateway* jaringan utama tidak tertimpa.
- Mendaftarkan `sstp-tunnel-stb.service` agar otomatis aktif saat *boot* dan *restart* otomatis jika terputus.
- Input kredensial dilakukan secara interaktif saat menjalankan skrip sehingga tidak perlu menyimpan *username* atau *password* ke repository.

## Persyaratan
- Sistem operasi berbasis Debian/Ubuntu/Armbian dengan akses `root` (`sudo`).
- Koneksi internet aktif ke server SSTP (umumnya menggunakan port `443`).
- Akun VPN SSTP (Host, Username, dan Password).

## Cara Pakai

1. **Clone repository**
~~~bash
git clone https://github.com/chikodoe/AUTO-TUNNEL.git
cd AUTO-TUNNEL
~~~

2. **Jalankan skrip installer**
~~~bash
sudo bash install-sstp.sh
~~~

3. **Masukkan detail koneksi saat diminta**
   - **Host VPN** (contoh: `idn31.tunnel.id`)
   - **Port SSTP** (tekan `Enter` untuk *default* `443`)
   - **Username VPN**
   - **Password VPN** (input disembunyikan saat diketik)

## Cek Status & Troubleshooting

- **Cek status service:**
~~~bash
sudo systemctl status sstp-tunnel-stb.service --no-pager -l
~~~

- **Cek IP interface tunnel `ppp0`:**
~~~bash
ip -4 addr show ppp0
~~~

- **Lihat log jika gagal konek:**
~~~bash
sudo journalctl -u sstp-tunnel-stb.service -n 30 --no-pager
~~~

## Catatan Keamanan
- Jangan menulis *username*, *password*, atau data kredensial sensitif langsung ke dalam file skrip yang di-*push* ke repository publik.
- Pastikan aturan port di sisi panel/dashboard tunnel dan *firewall* lokal (`ufw`) sudah sesuai dengan layanan tujuan (misalnya port SSH `22` atau port aplikasi lokal).
