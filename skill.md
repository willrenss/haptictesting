
# Project: [Nama App]

## Konsep
App ambient social-discovery untuk third places (kafe, coworking space).
Inti: deteksi mutual "open to connect" antar user yang sama-sama berada
di venue yang sama, pakai UWB (Nearby Interaction) untuk proximity+arah,
dengan fallback BLE untuk deteksi awal.

## Arsitektur
- SwiftUI, iOS 17+, pakai @Observable macro (bukan ObservableObject/StateObject)
- MVVM: View -> ViewModel -> Service layer
- NavigationRouter dengan per-tab path array (lihat pattern dari project Fokus)
- AppTab enum untuk tab navigation (jangan pakai nama 'Tab', conflict sama iOS 18)
- Color theming via Assets.xcassets, support dark mode

## Modul utama
1. Auth (placeholder dulu / Sign in with Apple)
2. Venue check-in (geofencing/manual)
3. Status toggle ("open to connect")
4. Proximity detection (BLE discovery -> UWB Nearby Interaction handoff)
5. Radar/Map UI (render jarak+arah relatif dari NI data)
6. Match notification (haptic via Core Haptics)
7. Icebreaker/prompt system per venue

## Constraints penting
- UWB Nearby Interaction butuh device iPhone 11+ (chip U1/U2), dan
  HARUS ada fallback UI/messaging untuk device yang nggak support
- Background BLE scanning di iOS terbatas — desain UX yang realistic
  soal kapan app perlu dibuka aktif vs bisa jalan background
- Privacy: status "open" harus eksplisit di-toggle user, jangan ada
  passive tracking tanpa consent
  
  
  Buatkan skeleton project SwiftUI baru untuk app ini sesuai CLAUDE.md.
Mulai dengan:
1. Struktur folder: Views/, ViewModels/, Models/, Services/, Utilities/
2. AppTab enum + NavigationRouter dengan path array per tab
   (pattern: setiap tab punya NavigationStack sendiri dengan path independen)
3. Root TabView yang switch antar tab pakai router ini
4. 4 tab utama: Home (radar/nearby), Venues, Activity (riwayat match), Profile
5. Placeholder view untuk masing-masing tab, cukup nampilin judul + icon dulu
6. Setup Assets.xcassets dengan color set basic (primary, secondary, background)
   yang support dark mode

Jangan implement logic apapun dulu, fokus skeleton + navigation yang jalan.

Sekarang buatkan Models dan Service layer (interface dulu, implementasi
boleh mock/stub):

1. Model: User, Venue, OpenStatus, ProximityMatch, IcebreakerPrompt
2. Service protocol:
   - ProximityService: scan BLE, handoff ke Nearby Interaction, expose
     publisher/stream untuk nearby matches (distance + direction)
   - VenueService: get venue info, check-in logic
   - MatchService: handle mutual-open logic, trigger notification

Buat versi Mock dari masing-masing service dulu (return dummy data),
supaya UI bisa dikembangkan dan ditest tanpa hardware UWB asli.
Gunakan @Observable untuk ViewModel yang consume service ini.


Implementasikan ProximityService asli menggunakan NearbyInteraction
framework:
1. Setup NISession, token exchange (asumsikan token exchange lewat
   MultipeerConnectivity untuk discovery awal — jelaskan tradeoff
   alternatif kalau ada, misal pakai server-mediated token exchange)
2. Handle NISessionDelegate untuk update distance+direction
3. Convert NIDistanceDirectionState jadi koordinat 2D sederhana
   (x,y relatif ke user) untuk dikonsumsi radar UI
4. Fallback handling kalau device nggak support UWB (cek
   NISession.deviceCapabilities)

Sertakan error handling untuk kasus: session invalidated, peer
out of range, device tidak support.
