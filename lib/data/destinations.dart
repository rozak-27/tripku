import 'package:flutter/material.dart';

import '../models/trip_items.dart';
import '../utils/format.dart';

class TemplateSpot {
  const TemplateSpot({
    required this.day,
    required this.hour,
    this.minute = 0,
    required this.title,
    required this.location,
    this.category = 'sightseeing',
    required this.lat,
    required this.lng,
    this.notes = '',
  });

  final int day;
  final int hour;
  final int minute;
  final String title;
  final String location;
  final String category;
  final double lat;
  final double lng;
  final String notes;
}

class Destination {
  const Destination({
    required this.id,
    required this.name,
    required this.region,
    required this.country,
    required this.category,
    this.categories = const [],
    required this.emoji,
    this.iconKey = 'landscape',
    this.durationHint = '3–4 hari',
    this.imageUrl = '',
    required this.rating,
    required this.description,
    required this.dailyCost,
    required this.bestTime,
    required this.highlights,
    required this.tips,
    required this.colors,
    required this.lat,
    required this.lng,
    required this.checklistType,
    required this.sampleItinerary,
  });

  final String id;
  final String name;
  final String region;
  final String country;
  final String category;

  /// Multi-kategori agar destinasi seperti Bali muncul di Budaya, Alam, maupun Pantai.
  final List<String> categories;
  final String emoji;
  final String iconKey;
  final String durationHint;
  final String imageUrl;
  final double rating;
  final String description;
  final double dailyCost;
  final String bestTime;
  final List<String> highlights;
  final List<String> tips;
  final List<Color> colors;
  final double lat;
  final double lng;
  final String checklistType;
  final List<TemplateSpot> sampleItinerary;

  List<String> get allCategories =>
      categories.isEmpty ? [category] : {category, ...categories}.toList();

  bool hasCategory(String cat) =>
      cat == 'Semua' ||
      allCategories.any((c) => c.toLowerCase() == cat.toLowerCase());

  String get location => region == country ? country : '$region, $country';

  String get stitchSubtitle => '$region · $category · $durationHint';

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) ||
        region.toLowerCase().contains(q) ||
        country.toLowerCase().contains(q) ||
        allCategories.any((c) => c.toLowerCase().contains(q));
  }

  List<ItineraryItem> buildSampleItinerary(DateTime startDate) {
    final base = dateOnly(startDate);
    return sampleItinerary.map((s) {
      final dt = DateTime(
        base.year,
        base.month,
        base.day + (s.day - 1),
        s.hour,
        s.minute,
      );
      return ItineraryItem(
        dateTime: dt,
        title: s.title,
        location: s.location,
        category: s.category,
        notes: s.notes,
        lat: s.lat,
        lng: s.lng,
      );
    }).toList();
  }
}

const destinationCategories = [
  'Semua',
  'Alam',
  'Budaya',
  'Kuliner',
  'Pantai',
  'Gunung',
];

const defaultTripCoverUrl =
    'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=1000&q=80';

const destinations = <Destination>[
  Destination(
    id: 'raja-ampat',
    name: 'Raja Ampat',
    region: 'Papua Barat',
    country: 'Indonesia',
    category: 'Alam',
    categories: ['Alam', 'Pantai'],
    emoji: '🐠',
    iconKey: 'forest',
    durationHint: '5–7 hari',
    imageUrl:
        'https://images.unsplash.com/photo-1516690561799-46d8f74f9abf?auto=format&fit=crop&w=1000&q=80',
    rating: 4.9,
    lat: -0.5000,
    lng: 130.6667,
    checklistType: 'Pantai',
    description:
        'Surga bawah laut dengan keanekaragaman hayati laut tertinggi di dunia dan gugusan pulau karst yang menakjubkan.',
    dailyCost: 2000000,
    bestTime: 'Oktober – April',
    highlights: ['Wayag', 'Piaynemo', 'Pasir Timbul', 'Cape Kri', 'Telaga Bintang'],
    tips: [
      'Siapkan kartu PIN izin masuk kawasan',
      'Bawa uang tunai secukupnya dari Sorong',
      'Gunakan sunscreen ramah terumbu karang',
    ],
    colors: [Color(0xFF0B57D0), Color(0xFF041E49)],
    sampleItinerary: [
      TemplateSpot(day: 1, hour: 9, title: 'Penyeberangan Sorong ke Waisai', location: 'Pelabuhan Waisai', category: 'transport', lat: -0.4317, lng: 130.8181),
      TemplateSpot(day: 1, hour: 15, title: 'Snorkeling Friwen Wall', location: 'Pulau Friwen', category: 'activity', lat: -0.4697, lng: 130.6844),
      TemplateSpot(day: 2, hour: 8, title: 'Puncak Piaynemo & Telaga Bintang', location: 'Piaynemo', lat: -0.5642, lng: 130.2708),
      TemplateSpot(day: 2, hour: 13, title: 'Desa Wisata Arborek', location: 'Pulau Arborek', lat: -0.5653, lng: 130.5144),
      TemplateSpot(day: 3, hour: 9, title: 'Pasir Timbul & Diving Cape Kri', location: 'Pulau Kri', category: 'activity', lat: -0.5567, lng: 130.6906),
    ],
  ),
  Destination(
    id: 'bali',
    name: 'Ubud & Bali',
    region: 'Bali',
    country: 'Indonesia',
    category: 'Budaya',
    categories: ['Budaya', 'Alam', 'Pantai', 'Kuliner'],
    emoji: '🏝️',
    iconKey: 'temple_buddhist',
    durationHint: '3–4 hari',
    imageUrl:
        'https://images.unsplash.com/photo-1537996194471-e657df975ab4?auto=format&fit=crop&w=1000&q=80',
    rating: 4.8,
    lat: -8.4095,
    lng: 115.1889,
    checklistType: 'Pantai',
    description:
        'Pusat seni dan budaya Bali dengan sawah terasering, pura bersejarah, hingga deretan pantai eksotis di selatan pulau.',
    dailyCost: 750000,
    bestTime: 'April – Oktober',
    highlights: ['Sawah Tegallalang', 'Ubud Monkey Forest', 'Pura Uluwatu', 'Pantai Melasti', 'Nusa Penida'],
    tips: [
      'Sewa motor untuk mobilitas fleksibel',
      'Kenakan sarung saat memasuki kawasan pura',
      'Datang pagi ke Tegallalang untuk cahaya terbaik',
    ],
    colors: [Color(0xFF0B57D0), Color(0xFF041E49)],
    sampleItinerary: [
      TemplateSpot(day: 1, hour: 9, title: 'Sawah Terasering Tegallalang', location: 'Tegallalang, Ubud', lat: -8.4312, lng: 115.2792),
      TemplateSpot(day: 1, hour: 12, minute: 30, title: 'Makan Siang Bebek Betutu', location: 'Pusat Ubud', category: 'food', lat: -8.5069, lng: 115.2625),
      TemplateSpot(day: 1, hour: 15, title: 'Ubud Monkey Forest & Pasar Seni', location: 'Ubud', lat: -8.5188, lng: 115.2585),
      TemplateSpot(day: 2, hour: 9, minute: 30, title: 'Bersantai di Pantai Melasti', location: 'Ungasan, Badung', lat: -8.8481, lng: 115.1604),
      TemplateSpot(day: 2, hour: 16, minute: 30, title: 'Sunset & Tari Kecak Uluwatu', location: 'Pura Luhur Uluwatu', lat: -8.8291, lng: 115.0849),
      TemplateSpot(day: 3, hour: 8, title: 'Day Trip Kelingking Beach', location: 'Nusa Penida', category: 'activity', lat: -8.7508, lng: 115.4744),
    ],
  ),
  Destination(
    id: 'surakarta',
    name: 'Surakarta',
    region: 'Jawa Tengah',
    country: 'Indonesia',
    category: 'Kuliner',
    categories: ['Kuliner', 'Budaya'],
    emoji: '🍜',
    iconKey: 'restaurant',
    durationHint: '2–3 hari',
    imageUrl:
        'https://images.unsplash.com/photo-1584810359583-96fc3448beaa?auto=format&fit=crop&w=1000&q=80',
    rating: 4.7,
    lat: -7.5755,
    lng: 110.8243,
    checklistType: 'Umum',
    description:
        'Kota budaya Jawa yang hangat dengan kuliner legendaris serabi Notosuman, tengkleng, timlo, dan keraton bersejarah.',
    dailyCost: 350000,
    bestTime: 'April – Oktober',
    highlights: ['Pura Mangkunegaran', 'Pasar Gede Hardjonagoro', 'Kampung Batik Kauman', 'Keraton Kasunanan', 'Galabo'],
    tips: [
      'Cicipi dawet telasih di Pasar Gede pagi hari',
      'Gunakan Batik Solo Trans untuk keliling kota',
      'Beli oleh-oleh serabi hangat sebelum pulang',
    ],
    colors: [Color(0xFF0B57D0), Color(0xFF041E49)],
    sampleItinerary: [
      TemplateSpot(day: 1, hour: 8, minute: 30, title: 'Sarapan & Kuliner Pasar Gede', location: 'Pasar Gede', category: 'food', lat: -7.5694, lng: 110.8313),
      TemplateSpot(day: 1, hour: 10, minute: 30, title: 'Tur Pura Mangkunegaran', location: 'Banjarsari', lat: -7.5671, lng: 110.8228),
      TemplateSpot(day: 2, hour: 9, title: 'Belanja di Kampung Batik Kauman', location: 'Kauman', lat: -7.5742, lng: 110.8267),
      TemplateSpot(day: 2, hour: 19, title: 'Nasi Liwet Malam Keprabon', location: 'Keprabon', category: 'food', lat: -7.5686, lng: 110.8253),
      TemplateSpot(day: 3, hour: 9, title: 'Museum Batik Danar Hadi & Serabi Notosuman', location: 'Slamet Riyadi', category: 'food', lat: -7.5692, lng: 110.8147),
    ],
  ),
  Destination(
    id: 'bromo',
    name: 'Taman Nasional Bromo',
    region: 'Jawa Timur',
    country: 'Indonesia',
    category: 'Alam',
    categories: ['Alam', 'Gunung'],
    emoji: '🌋',
    iconKey: 'landscape',
    durationHint: '2–3 hari',
    imageUrl:
        'https://images.unsplash.com/photo-1588668214407-6ea9a6d8c272?auto=format&fit=crop&w=1000&q=80',
    rating: 4.8,
    lat: -7.9425,
    lng: 112.9530,
    checklistType: 'Gunung',
    description:
        'Kaldera gunung api ikonik dengan lautan pasir luas dan panorama matahari terbit terbaik dari Penanjakan.',
    dailyCost: 450000,
    bestTime: 'Mei – September',
    highlights: ['Sunrise Penanjakan', 'Kawah Bromo', 'Lautan Pasir', 'Bukit Teletubbies', 'Air Terjun Madakaripura'],
    tips: [
      'Bawa jaket tebal karena suhu dini hari di bawah 8°C',
      'Pesan jeep 4WD dan tiket booking online TNBTS',
      'Siapkan kacamata dan masker debu',
    ],
    colors: [Color(0xFF0B57D0), Color(0xFF041E49)],
    sampleItinerary: [
      TemplateSpot(day: 1, hour: 14, title: 'Check-in Cemoro Lawang', location: 'Probolinggo', category: 'accommodation', lat: -7.9219, lng: 112.9656),
      TemplateSpot(day: 2, hour: 3, minute: 30, title: 'Jeep Sunrise Penanjakan 1', location: 'Penanjakan', category: 'activity', lat: -7.9044, lng: 112.9481),
      TemplateSpot(day: 2, hour: 7, title: 'Kawah Bromo & Pasir Berbisik', location: 'Kaldera Tengger', category: 'activity', lat: -7.9425, lng: 112.9530),
      TemplateSpot(day: 3, hour: 9, title: 'Air Terjun Madakaripura', location: 'Lumbang', lat: -7.8492, lng: 113.0189),
    ],
  ),
  Destination(
    id: 'makassar',
    name: 'Makassar',
    region: 'Sulawesi Selatan',
    country: 'Indonesia',
    category: 'Kuliner',
    categories: ['Kuliner', 'Alam', 'Pantai'],
    emoji: '🍲',
    iconKey: 'restaurant',
    durationHint: '3 hari',
    imageUrl:
        'https://images.unsplash.com/photo-1596402184320-417e7178b2cd?auto=format&fit=crop&w=1000&q=80',
    rating: 4.6,
    lat: -5.1477,
    lng: 119.4327,
    checklistType: 'Pantai',
    description:
        'Gerbang Indonesia Timur dengan surga kuliner Coto Makassar, Konro, Pisang Epe di tepi Pantai Losari, serta karst Rammang-Rammang.',
    dailyCost: 450000,
    bestTime: 'Mei – Oktober',
    highlights: ['Pantai Losari', 'Benteng Rotterdam', 'Rammang-Rammang', 'Pulau Samalona', 'Kuliner Jl. Nusantara'],
    tips: [
      'Cicipi Coto Makassar saat makan siang',
      'Nikmati Pisang Epe hangat sambil menunggu sunset Losari',
      'Perahu pagi hari terbaik untuk menyusuri Rammang-Rammang',
    ],
    colors: [Color(0xFF0B57D0), Color(0xFF041E49)],
    sampleItinerary: [
      TemplateSpot(day: 1, hour: 10, title: 'Benteng Fort Rotterdam', location: 'Ujung Pandang', lat: -5.1339, lng: 119.4053),
      TemplateSpot(day: 1, hour: 12, minute: 30, title: 'Makan Siang Coto Nusantara', location: 'Jl. Nusantara', category: 'food', lat: -5.1302, lng: 119.4036),
      TemplateSpot(day: 1, hour: 17, minute: 30, title: 'Sunset & Pisang Epe Pantai Losari', location: 'Pantai Losari', category: 'food', lat: -5.1436, lng: 119.4079),
      TemplateSpot(day: 2, hour: 8, title: 'Susur Sungai Karst Rammang-Rammang', location: 'Maros', category: 'activity', lat: -4.9286, lng: 119.6169),
      TemplateSpot(day: 3, hour: 9, title: 'Snorkeling Pulau Samalona', location: 'Selat Makassar', category: 'activity', lat: -5.1253, lng: 119.3428),
    ],
  ),
  Destination(
    id: 'yogyakarta',
    name: 'Yogyakarta & Dieng',
    region: 'DI Yogyakarta',
    country: 'Indonesia',
    category: 'Budaya',
    categories: ['Budaya', 'Kuliner', 'Alam', 'Gunung'],
    emoji: '🛕',
    iconKey: 'temple_buddhist',
    durationHint: '4–5 hari',
    imageUrl:
        'https://images.unsplash.com/photo-1584810359583-96fc3448beaa?auto=format&fit=crop&w=1000&q=80',
    rating: 4.8,
    lat: -7.7956,
    lng: 110.3695,
    checklistType: 'Umum',
    description:
        'Perpaduan klasik budaya Keraton Yogyakarta, kemegahan Borobudur–Prambanan, hingga sejuknya dataran tinggi Dieng.',
    dailyCost: 400000,
    bestTime: 'April – Oktober',
    highlights: ['Keraton Yogyakarta', 'Candi Borobudur', 'Candi Prambanan', 'Jalan Malioboro', 'Kompleks Candi Arjuna Dieng'],
    tips: [
      'Pesan tiket naik struktur Candi Borobudur jauh hari',
      'Siapkan pakaian hangat jika lanjut ke Dieng',
      'Nikmati suasana malam Prawirotaman dan Malioboro',
    ],
    colors: [Color(0xFF0B57D0), Color(0xFF041E49)],
    sampleItinerary: [
      TemplateSpot(day: 1, hour: 8, minute: 30, title: 'Tiba di Stasiun Tugu', location: 'Yogyakarta', category: 'transport', lat: -7.7892, lng: 110.3635),
      TemplateSpot(day: 1, hour: 13, title: 'Keraton Yogyakarta & Taman Sari', location: 'Kraton', lat: -7.8053, lng: 110.3642),
      TemplateSpot(day: 1, hour: 19, title: 'Makan malam Prawirotaman', location: 'Jalan Prawirotaman', category: 'food', lat: -7.8190, lng: 110.3712),
      TemplateSpot(day: 2, hour: 7, title: 'Eksplor Candi Borobudur', location: 'Magelang', lat: -7.6079, lng: 110.2038),
      TemplateSpot(day: 2, hour: 15, minute: 30, title: 'Sunset Candi Prambanan', location: 'Sleman', lat: -7.7520, lng: 110.4915),
      TemplateSpot(day: 3, hour: 11, title: 'Kompleks Candi Arjuna & Kawah Sikidang', location: 'Dataran Tinggi Dieng', lat: -7.2049, lng: 109.9070),
    ],
  ),
  Destination(
    id: 'labuan-bajo',
    name: 'Labuan Bajo',
    region: 'Nusa Tenggara Timur',
    country: 'Indonesia',
    category: 'Alam',
    categories: ['Alam', 'Pantai'],
    emoji: '🦎',
    iconKey: 'beach_access',
    durationHint: '4 hari',
    imageUrl:
        'https://images.unsplash.com/photo-1518509562904-e7ef99cdcc86?auto=format&fit=crop&w=1000&q=80',
    rating: 4.9,
    lat: -8.4964,
    lng: 119.8877,
    checklistType: 'Pantai',
    description:
        'Gerbang menuju Taman Nasional Komodo. Nikmati sailing trip phinisi, Pink Beach, dan puncak ikonik Pulau Padar.',
    dailyCost: 1200000,
    bestTime: 'April – Desember',
    highlights: ['Pulau Padar', 'Pulau Komodo', 'Pink Beach', 'Manta Point', 'Goa Rangko'],
    tips: [
      'Pesan kapal sailing jauh hari sebelum musim liburan',
      'Gunakan sepatu nyaman untuk mendaki Pulau Padar',
      'Selalu ikuti arahan ranger di Pulau Komodo',
    ],
    colors: [Color(0xFF0B57D0), Color(0xFF041E49)],
    sampleItinerary: [
      TemplateSpot(day: 1, hour: 16, title: 'Sunset Bukit Sylvia', location: 'Labuan Bajo', lat: -8.4589, lng: 119.8744),
      TemplateSpot(day: 2, hour: 5, minute: 30, title: 'Trekking Sunrise Pulau Padar', location: 'TN Komodo', category: 'activity', lat: -8.6508, lng: 119.5592),
      TemplateSpot(day: 2, hour: 10, title: 'Pink Beach & Pulau Komodo', location: 'TN Komodo', lat: -8.6012, lng: 119.5198),
      TemplateSpot(day: 3, hour: 9, title: 'Berenang di Goa Rangko', location: 'Boleng', category: 'activity', lat: -8.4422, lng: 119.9675),
    ],
  ),
  Destination(
    id: 'bandung',
    name: 'Bandung',
    region: 'Jawa Barat',
    country: 'Indonesia',
    category: 'Kuliner',
    categories: ['Kuliner', 'Alam', 'Gunung'],
    emoji: '🌄',
    iconKey: 'restaurant',
    durationHint: '3 hari',
    imageUrl:
        'https://images.unsplash.com/photo-1555899434-94d1368aa7af?auto=format&fit=crop&w=1000&q=80',
    rating: 4.6,
    lat: -6.9175,
    lng: 107.6191,
    checklistType: 'Umum',
    description:
        'Kota berudara sejuk dengan kafe kreatif, jalan bersejarah Braga, serta wisata kawah dan kebun teh di selatan dan utara.',
    dailyCost: 400000,
    bestTime: 'Sepanjang tahun',
    highlights: ['Jalan Braga', 'Kawah Putih Ciwidey', 'Tangkuban Perahu', 'Lembang', 'Dago Atas'],
    tips: [
      'Naik kereta cepat Whoosh untuk akses bebas macet',
      'Siapkan jaket ringan untuk area Ciwidey dan Lembang',
      'Jelajahi kuliner pagi di sekitar Cisangkuy dan Gempol',
    ],
    colors: [Color(0xFF0B57D0), Color(0xFF041E49)],
    sampleItinerary: [
      TemplateSpot(day: 1, hour: 8, minute: 30, title: 'Kawah Putih & Rancabali', location: 'Ciwidey', lat: -7.1662, lng: 107.4021),
      TemplateSpot(day: 1, hour: 18, title: 'Kopi & Kuliner Jalan Braga', location: 'Braga', category: 'food', lat: -6.9178, lng: 107.6096),
      TemplateSpot(day: 2, hour: 9, title: 'Tangkuban Perahu & Lembang', location: 'Lembang', lat: -6.7596, lng: 107.6098),
      TemplateSpot(day: 3, hour: 10, title: 'Gedung Sate & Batagor Burangrang', location: 'Bandung Kota', category: 'food', lat: -6.9025, lng: 107.6188),
    ],
  ),
  Destination(
    id: 'lombok',
    name: 'Lombok & Gili',
    region: 'Nusa Tenggara Barat',
    country: 'Indonesia',
    category: 'Alam',
    categories: ['Alam', 'Pantai', 'Gunung'],
    emoji: '🏖️',
    iconKey: 'beach_access',
    durationHint: '4–5 hari',
    imageUrl:
        'https://images.unsplash.com/photo-1573790387438-4da905039392?auto=format&fit=crop&w=1000&q=80',
    rating: 4.7,
    lat: -8.6500,
    lng: 116.3249,
    checklistType: 'Pantai',
    description:
        'Garis pantai Mandalika yang tenang, pulau Gili bebas polusi kendaraan, dan air terjun megah di kaki Rinjani.',
    dailyCost: 600000,
    bestTime: 'Mei – September',
    highlights: ['Bukit Merese', 'Gili Trawangan', 'Pantai Tanjung Aan', 'Air Terjun Tiu Kelep', 'Desa Sade'],
    tips: [
      'Sewa sepeda untuk keliling Gili Trawangan',
      'Cicipi Ayam Taliwang asli di Mataram',
      'Datang ke Bukit Merese menjelang matahari terbenam',
    ],
    colors: [Color(0xFF0B57D0), Color(0xFF041E49)],
    sampleItinerary: [
      TemplateSpot(day: 1, hour: 10, title: 'Desa Sade & Pantai Tanjung Aan', location: 'Mandalika', lat: -8.9081, lng: 116.3228),
      TemplateSpot(day: 1, hour: 17, title: 'Sunset Bukit Merese', location: 'Mandalika', lat: -8.9136, lng: 116.3197),
      TemplateSpot(day: 2, hour: 9, title: 'Snorkeling & Sepeda Gili Trawangan', location: 'Gili Trawangan', category: 'activity', lat: -8.3486, lng: 116.0383),
      TemplateSpot(day: 3, hour: 9, title: 'Air Terjun Tiu Kelep', location: 'Senaru', lat: -8.3019, lng: 116.4050),
    ],
  ),
  Destination(
    id: 'danau-toba',
    name: 'Danau Toba',
    region: 'Sumatera Utara',
    country: 'Indonesia',
    category: 'Alam',
    categories: ['Alam', 'Budaya'],
    emoji: '🏞️',
    iconKey: 'landscape',
    durationHint: '3–4 hari',
    imageUrl:
        'https://images.unsplash.com/photo-1620549146396-9024d914cd99?auto=format&fit=crop&w=1000&q=80',
    rating: 4.6,
    lat: 2.6845,
    lng: 98.8756,
    checklistType: 'Umum',
    description:
        'Danau vulkanik terbesar di dunia dengan Pulau Samosir di tengahnya dan warisan budaya Batak yang kental.',
    dailyCost: 400000,
    bestTime: 'Juni – Agustus',
    highlights: ['Pulau Samosir', 'Air Terjun Sipiso-piso', 'Bukit Holbung', 'Desa Tomok', 'Huta Siallagan'],
    tips: [
      'Terbang melalui Bandara Silangit agar lebih dekat',
      'Menginap di tepi danau kawasan Tuktuk Siadong',
      'Saksikan pertunjukan tari Sigale-gale di Tomok',
    ],
    colors: [Color(0xFF0B57D0), Color(0xFF041E49)],
    sampleItinerary: [
      TemplateSpot(day: 1, hour: 10, title: 'Air Terjun Sipiso-piso', location: 'Karo', lat: 2.9165, lng: 98.5197),
      TemplateSpot(day: 2, hour: 9, title: 'Desa Tomok & Huta Siallagan', location: 'Pulau Samosir', lat: 2.6525, lng: 98.8617),
      TemplateSpot(day: 3, hour: 8, title: 'Panorama Bukit Holbung', location: 'Samosir', lat: 2.5369, lng: 98.7006),
    ],
  ),
  Destination(
    id: 'kyoto',
    name: 'Kyoto & Osaka',
    region: 'Kansai',
    country: 'Jepang',
    category: 'Budaya',
    categories: ['Budaya', 'Kuliner'],
    emoji: '⛩️',
    iconKey: 'temple_buddhist',
    durationHint: '6–8 hari',
    imageUrl:
        'https://images.unsplash.com/photo-1493976040374-85c8e12f0c0e?auto=format&fit=crop&w=1000&q=80',
    rating: 4.9,
    lat: 35.0116,
    lng: 135.7681,
    checklistType: 'Luar Negeri',
    description:
        'Kuil seribu gerbang merah Fushimi Inari, hutan bambu Arashiyama, serta semarak kuliner jalanan Dotonbori di Osaka.',
    dailyCost: 2200000,
    bestTime: 'Maret – Mei, November',
    highlights: ['Fushimi Inari Taisha', 'Arashiyama', 'Kiyomizu-dera', 'Gion', 'Dotonbori Osaka'],
    tips: [
      'Gunakan kartu ICOCA atau Suica untuk kereta & bus',
      'Kunjungi Fushimi Inari sebelum pukul 08:00 pagi',
      'Siapkan sepatu jalan kaki yang empuk',
    ],
    colors: [Color(0xFF0B57D0), Color(0xFF041E49)],
    sampleItinerary: [
      TemplateSpot(day: 1, hour: 7, minute: 30, title: 'Fushimi Inari Taisha', location: 'Fushimi-ku, Kyoto', lat: 34.9671, lng: 135.7727),
      TemplateSpot(day: 1, hour: 14, title: 'Kiyomizu-dera & Distrik Gion', location: 'Higashiyama', lat: 34.9949, lng: 135.7850),
      TemplateSpot(day: 2, hour: 8, minute: 30, title: 'Hutan Bambu Arashiyama & Kinkaku-ji', location: 'Kyoto', lat: 35.0170, lng: 135.6713),
      TemplateSpot(day: 3, hour: 17, title: 'Kuliner Malam Dotonbori', location: 'Namba, Osaka', category: 'food', lat: 34.6687, lng: 135.5013),
    ],
  ),
  Destination(
    id: 'tokyo',
    name: 'Tokyo',
    region: 'Kanto',
    country: 'Jepang',
    category: 'Budaya',
    categories: ['Budaya', 'Kuliner'],
    emoji: '🗼',
    iconKey: 'location_city',
    durationHint: '5–7 hari',
    imageUrl:
        'https://images.unsplash.com/photo-1540959733332-eab4deabeeaf?auto=format&fit=crop&w=1000&q=80',
    rating: 4.8,
    lat: 35.6762,
    lng: 139.6503,
    checklistType: 'Luar Negeri',
    description:
        'Metropolis modern yang memadukan kuil bersejarah Asakusa, distrik pop Shibuya–Akihabara, dan kuliner kelas dunia.',
    dailyCost: 2500000,
    bestTime: 'Maret – Mei, Oktober – November',
    highlights: ['Senso-ji Asakusa', 'Shibuya Crossing', 'Shinjuku Gyoen', 'Tsukiji Market', 'Tokyo Skytree'],
    tips: [
      'Gunakan Tokyo Subway Ticket 72 jam untuk hemat',
      'Siapkan eSIM sebelum keberangkatan',
      'Bawa kantong kecil untuk sampah pribadi',
    ],
    colors: [Color(0xFF0B57D0), Color(0xFF041E49)],
    sampleItinerary: [
      TemplateSpot(day: 1, hour: 9, title: 'Kuil Senso-ji & Tokyo Skytree', location: 'Asakusa', lat: 35.7148, lng: 139.7967),
      TemplateSpot(day: 2, hour: 10, title: 'Meiji Jingu & Shibuya Sky', location: 'Shibuya', lat: 35.6595, lng: 139.7004),
      TemplateSpot(day: 3, hour: 9, title: 'Sarapan Sushi Pasar Tsukiji', location: 'Chuo', category: 'food', lat: 35.6655, lng: 139.7707),
    ],
  ),
  Destination(
    id: 'seoul',
    name: 'Seoul',
    region: 'Seoul',
    country: 'Korea Selatan',
    category: 'Kuliner',
    categories: ['Kuliner', 'Budaya'],
    emoji: '🏯',
    iconKey: 'castle',
    durationHint: '5 hari',
    imageUrl:
        'https://images.unsplash.com/photo-1538485399081-7191377e8241?auto=format&fit=crop&w=1000&q=80',
    rating: 4.7,
    lat: 37.5665,
    lng: 126.9780,
    checklistType: 'Luar Negeri',
    description:
        'Istana kerajaan Gyeongbokgung, desa tradisional Bukchon, dan pasar kuliner malam Myeongdong serta Gwangjang.',
    dailyCost: 2000000,
    bestTime: 'April – Mei, September – November',
    highlights: ['Gyeongbokgung', 'Bukchon Hanok', 'Myeongdong Night Market', 'Gwangjang Market', 'N Seoul Tower'],
    tips: [
      'Gunakan kartu T-money untuk subway dan bus',
      'Unduh aplikasi Naver Map untuk navigasi akurat',
      'Masuk istana gratis bila mengenakan Hanbok',
    ],
    colors: [Color(0xFF0B57D0), Color(0xFF041E49)],
    sampleItinerary: [
      TemplateSpot(day: 1, hour: 9, minute: 30, title: 'Gyeongbokgung & Bukchon Hanok', location: 'Jongno-gu', lat: 37.5796, lng: 126.9770),
      TemplateSpot(day: 1, hour: 18, title: 'Street Food Myeongdong', location: 'Jung-gu', category: 'food', lat: 37.5636, lng: 126.9869),
      TemplateSpot(day: 2, hour: 10, title: 'Kuliner Pasar Gwangjang & N Seoul Tower', location: 'Seoul', category: 'food', lat: 37.5700, lng: 126.9996),
      TemplateSpot(day: 3, hour: 13, title: 'Kafe & Jalanan Hongdae', location: 'Mapo-gu', lat: 37.5563, lng: 126.9237),
    ],
  ),
  Destination(
    id: 'interlaken',
    name: 'Interlaken',
    region: 'Bern',
    country: 'Swiss',
    category: 'Alam',
    categories: ['Alam', 'Gunung'],
    emoji: '🏔️',
    iconKey: 'landscape',
    durationHint: '4–5 hari',
    imageUrl:
        'https://images.unsplash.com/photo-1530122037265-a5f1f91d3b99?auto=format&fit=crop&w=1000&q=80',
    rating: 4.9,
    lat: 46.6863,
    lng: 7.8632,
    checklistType: 'Luar Negeri',
    description:
        'Kota di antara Danau Thun dan Brienz dengan latar Pegunungan Alpen, lembah Lauterbrunnen, dan puncak Jungfraujoch.',
    dailyCost: 4000000,
    bestTime: 'Juni – September',
    highlights: ['Lauterbrunnen', 'Jungfraujoch', 'Grindelwald First', 'Danau Brienz', 'Harder Kulm'],
    tips: [
      'Gunakan Swiss Travel Pass untuk kereta dan kapal danau',
      'Cek webcam puncak gunung pagi hari sebelum naik',
      'Bawa botol minum isi ulang (air pancuran kota siap minum)',
    ],
    colors: [Color(0xFF0B57D0), Color(0xFF041E49)],
    sampleItinerary: [
      TemplateSpot(day: 1, hour: 10, title: 'Lembah Lauterbrunnen & Harder Kulm', location: 'Lauterbrunnen', lat: 46.5935, lng: 7.9091),
      TemplateSpot(day: 2, hour: 8, title: 'Kereta Gunung Jungfraujoch', location: 'Bernese Oberland', category: 'activity', lat: 46.5475, lng: 7.9851),
      TemplateSpot(day: 3, hour: 9, minute: 30, title: 'Grindelwald First & Danau Brienz', location: 'Grindelwald', lat: 46.6591, lng: 8.0558),
    ],
  ),
];

Destination? destinationById(String id) {
  for (final d in destinations) {
    if (d.id == id) return d;
  }
  return null;
}

Destination? findDestinationByText(String text) {
  final q = text.trim().toLowerCase();
  if (q.isEmpty) return null;
  for (final d in destinations) {
    final firstWord = d.name.split(' ').first.toLowerCase();
    if (q.contains(d.name.toLowerCase()) ||
        (firstWord.length >= 4 && q.contains(firstWord)) ||
        d.location.toLowerCase() == q ||
        d.id == q) {
      return d;
    }
  }
  return null;
}

String coverUrlForTrip(String destinationText) =>
    findDestinationByText(destinationText)?.imageUrl ?? defaultTripCoverUrl;
