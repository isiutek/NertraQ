# apps/netraq

Aplikasi Flutter NetraQ (Android).

```
lib/
  app.dart                 MaterialApp + tema
  design/                  Sistem desain: token, tema, komponen (StatusDot, QBadge, MetricBar, ServerCard)
  features/
    shell/                 Navigasi 4 tab: Server, Terminal, File, Aktivitas
    servers/               Daftar server, detail Q-Score, pratinjau onboarding
    placeholders/          Layar sementara untuk modul fase berikutnya
```

Folder `android/` dibuat otomatis oleh workflow **Bootstrap Android** (`flutter create`) pada push pertama.

```bash
flutter pub get
flutter test
flutter run
```
