# ProxView Mobile (Flutter)

**ProxView** adalah aplikasi mobile multi-platform berbasis **Flutter** untuk **Monitoring Infrastruktur Proxmox VE, Target Jaringan (ICMP Ping & TCP Socket), Utilitas Diagnostik Jaringan (Ping, Traceroute, IP Scan), Analitik Kinerja SLA & MTBF (ITIL), Ekspor Laporan PDF, serta Sistem Penanganan Tiket Insiden & Panggilan Darurat (Emergency Call via FCM & CallKit)** secara *real-time*.

---

## Arsitektur & Struktur Proyek

Aplikasi ini dibangun menggunakan pola arsitektur **MVVM (Model–View–ViewModel)** dengan state management **Provider**:

```text
lib/
├── core/
│   ├── theme/
│   │   └── app_theme.dart                  # Tema adaptif Light/Dark mode (ProxViewThemeColors) & warna indikator status
│   └── utils/
│       ├── formatters.dart                 # Formatter persentase, latensi, tanggal, waktu, dan durasi
│       └── network_tool_validator.dart     # Validasi IPv4/IPv6/Domain/CIDR & proteksi OS Command Injection
├── models/
│   ├── alert_incident_model.dart           # Model Alert, Tiket Insiden (#INC-YYYY-XXXX), & Statistik
│   ├── analytics_model.dart                # Model Metrik SLA ITIL (Availability, MTTR, MTBF, Uptime/Downtime)
│   ├── dashboard_model.dart                # Model Status Global & Ringkasan Dashboard
│   ├── log_model.dart                      # Model Task Log, Cluster Log Proxmox, & System Audit Log
│   ├── network_target_model.dart           # Model Target ICMP Ping / TCP Socket & Riwayat Latency
│   ├── network_tool_model.dart             # Model Utilitas Network Tools (Ping, Traceroute, IP Scan)
│   ├── proxmox_model.dart                  # Model Server, Node Fisik, VM (QEMU), Container (LXC), & Storage
│   └── user_model.dart                     # Model Pengguna & Role (Teknisi / Kepala Bidang)
├── services/
│   ├── api_service.dart                    # HTTP Client (Dio) ApiService (/api/mobile/v1)
│   ├── notification_service.dart           # Local Notification & Android Foreground Service / Emergency Call
│   ├── pdf_export_service.dart             # Layanan unduh, buka, dan bagikan Laporan PDF
│   ├── push_notification_service.dart      # Integrasi Firebase Cloud Messaging (FCM) & CallKit Incoming
│   └── storage_service.dart                # Penyimpanan Token (FlutterSecureStorage) & Preferensi
├── viewmodels/
│   ├── alert_incident_viewmodel.dart       # State & polling insiden aktif, join/resolve tiket
│   ├── analytics_viewmodel.dart            # State analitik SLA & MTBF (24h, 7d, 30d)
│   ├── auth_viewmodel.dart                 # State otentikasi 3-Faktor & manajemen sesi
│   ├── dashboard_viewmodel.dart            # State ringkasan metrik & grafik RRD cluster
│   ├── log_viewmodel.dart                  # State log task, cluster, & audit internal
│   ├── network_tools_viewmodel.dart        # State eksekusi & riwayat Ping, Traceroute, IP Scan
│   ├── network_viewmodel.dart              # State daftar target jaringan & riwayat latency
│   ├── proxmox_viewmodel.dart              # State cluster Proxmox, node, VM, LXC, & storage
│   └── theme_viewmodel.dart                # State preferensi Mode Terang / Mode Gelap
├── views/
│   ├── alerts_incidents_view.dart          # Halaman Alert Aktif, Tiket Insiden, & Riwayat
│   ├── common_widgets.dart                 # Komponen UI reusable (AppFeedback, StatusBadge, dll.)
│   ├── dashboard_view.dart                 # Halaman Dashboard utama (Teknisi & Kepala Bidang)
│   ├── emergency_call_view.dart            # Layar alarm panggilan darurat penuh (action_type: Call)
│   ├── login_view.dart                     # Halaman Login Otentikasi 3-Faktor
│   ├── logs_view.dart                      # Halaman Log Task, Cluster Proxmox, & Audit Sistem
│   ├── main_shell_view.dart                # Navigasi utama berbasis Role & Background Polling
│   ├── network_targets_view.dart           # Halaman Monitoring Target ICMP Ping & TCP Socket
│   ├── network_tools_view.dart             # Halaman Utilitas Diagnostik Ping, Traceroute, & IP Scan
│   ├── pdf_export_sheet.dart               # Bottom Sheet pemilihan parameter & unduh Laporan PDF
│   ├── proxmox_view.dart                   # Halaman Detail Node, VM, LXC, & Storage Proxmox VE
│   ├── resource_view.dart                  # Halaman Ringkasan Resource (khusus Kepala Bidang)
│   ├── settings_view.dart                  # Halaman Profil, Tema Gelap/Terang, Diagnostik, & Endpoint Server
│   ├── sla_analytics_view.dart             # Halaman Analitik SLA/MTBF & Grafik Kinerja ITIL
│   └── splash_view.dart                    # Splash Screen & Auto-Login pengecekan sesi
└── main.dart                               # Entry point aplikasi (ProxViewApp)
```

---

## Fitur Utama

1. **Otentikasi 3-Faktor & Multi-Role (`Teknisi` & `Kepala Bidang`)**:
   - Validasi `Username`, `Password`, dan `API Token` (token heksadesimal dari Web Admin ProxView).
   - Tampilan menu dan aksi menyesuaikan hak akses pengguna secara otomatis.
2. **Monitoring Cluster Proxmox VE Real-Time**:
   - Pemantauan metrik Node Fisik (CPU, RAM, I/O Delay, Load Average, Network RX/TX, Uptime).
   - Pemantauan Virtual Machine (`QEMU`), Container (`LXC`), serta kapasitas `Storage`.
3. **Monitoring Jaringan (ICMP Ping & TCP Socket) & Network Tools**:
   - Pemantauan status `UP`/`DOWN` dan grafik riwayat *latency* per target.
   - Utilitas diagnostik jaringan langsung dari server: **Ping**, **Traceroute**, dan **IP Scan (Nmap)** dengan validasi ketat IPv4/IPv6/CIDR.
4. **Manajemen Insiden & Panggilan Darurat (`Emergency Call`)**:
   - Push notification berbasis **FCM** + **CallKit** serta polling otomatis gangguan aktif.
   - Siklus penanganan tiket terintegrasi: **Tangani Gangguan (`Join`)** hingga **Tandai Selesai (`Resolve`)** saat target berstatus `RECOVERED`.
5. **Analitik Kinerja Sistem (ITIL SLA & MTBF) & Ekspor PDF**:
   - Perhitungan *Availability (%)*, *MTTR*, *MTBF*, *Total Uptime*, *Total Downtime*, dan visualisasi grafik periodik (`24h`, `7d`, `30d`).
   - Pengunduhan dan pembagian laporan resmi dalam format PDF.

---

## Menjalankan Proyek

```bash
# 1. Unduh seluruh dependensi paket
flutter pub get

# 2. Jalankan analisis kode statis
flutter analyze

# 3. Jalankan pengujian otomatis
flutter test

# 4. Jalankan aplikasi
flutter run
```
