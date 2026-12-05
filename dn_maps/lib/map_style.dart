/// Gaya tampilan peta DN Maps: Biasa atau Satelit.
///
/// Biasa memakai ubin OpenStreetMap, Satelit memakai citra Esri World
/// Imagery — keduanya gratis tanpa API key. Pilihan tersimpan di
/// [AppSettings.mapType] ('standard' | 'satellite').
library;

const String kMapTypeStandard = 'standard';
const String kMapTypeSatellite = 'satellite';

const String kOsmStandardTemplate =
    'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const String kEsriSatelliteTemplate =
    'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';

/// Template URL ubin untuk jenis peta yang dipilih.
/// Nilai tak dikenal kembali ke peta Biasa.
String tileUrlTemplateFor(String mapType) =>
    mapType == kMapTypeSatellite
        ? kEsriSatelliteTemplate
        : kOsmStandardTemplate;

/// Label Indonesia untuk jenis peta.
String mapTypeLabel(String mapType) =>
    mapType == kMapTypeSatellite ? 'Satelit' : 'Biasa';
