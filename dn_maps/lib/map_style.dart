/// Gaya tampilan peta DN Maps: Biasa atau Satelit.
///
/// Biasa memakai ubin CartoDB Positron (terang, bersih, modern),
/// Satelit memakai citra Esri World Imagery — keduanya gratis tanpa
/// API key. Pilihan tersimpan di [AppSettings.mapType]
/// ('standard' | 'satellite'). Revisi 5: tema aplikasi tunggal
/// (terang, ala Google Maps), jadi tidak ada lagi varian ubin gelap.
library;

const String kMapTypeStandard = 'standard';
const String kMapTypeSatellite = 'satellite';

const String kCartoPositronTemplate =
    'https://basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png';
const String kEsriSatelliteTemplate =
    'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';

/// Template URL ubin untuk jenis peta yang dipilih.
/// Nilai tak dikenal kembali ke peta Biasa.
String tileUrlTemplateFor(String mapType) =>
    mapType == kMapTypeSatellite
        ? kEsriSatelliteTemplate
        : kCartoPositronTemplate;

/// Label Indonesia untuk jenis peta.
String mapTypeLabel(String mapType) =>
    mapType == kMapTypeSatellite ? 'Satelit' : 'Biasa';
