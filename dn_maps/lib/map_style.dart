/// Gaya tampilan peta DN Maps: Biasa atau Satelit.
///
/// Biasa memakai ubin OSM Klasik (OpenStreetMap Standard), Satelit
/// memakai citra Esri World Imagery — keduanya gratis tanpa API key.
/// Pilihan tersimpan di [AppSettings.mapType]
/// ('standard' | 'satellite'). Revisi 7: default OSM Klasik
/// (keputusan user 2026-12-05 15:46) — CartoDB Positron/Voyager
/// dicabut karena kini minta API key (ubinnya berisi watermark
/// "API KEY REQUIRED"). Revisi 15: pilihan Satelit diperbaiki agar
/// benar-benar mengubah peta (sebelumnya tidak berpengaruh karena
/// provider tile mengabaikan template yang dipilih).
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
