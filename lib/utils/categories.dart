import 'package:flutter/material.dart';

class AppCategory {
  const AppCategory(this.key, this.label, this.icon, this.color);
  final String key;
  final String label;
  final IconData icon;
  final Color color;
}

const _duoBlue = Color(0xFF1CB0F6);
const _duoPurple = Color(0xFFA560E8);
const _duoOrange = Color(0xFFFF9600);
const _duoGreen = Color(0xFF58CC02);
const _duoRed = Color(0xFFFF4B4B);
const _duoSlate = Color(0xFF5E6B80);

const expenseCategories = <AppCategory>[
  AppCategory('transport', 'Transportasi', Icons.directions_car, _duoBlue),
  AppCategory('accommodation', 'Akomodasi', Icons.hotel, _duoPurple),
  AppCategory('food', 'Makanan', Icons.restaurant, _duoOrange),
  AppCategory('activity', 'Aktivitas', Icons.local_activity, _duoGreen),
  AppCategory('shopping', 'Belanja', Icons.shopping_bag, _duoRed),
  AppCategory('other', 'Lainnya', Icons.more_horiz, _duoSlate),
];

const itineraryCategories = <AppCategory>[
  AppCategory('sightseeing', 'Wisata', Icons.photo_camera, _duoBlue),
  AppCategory('food', 'Kuliner', Icons.restaurant, _duoOrange),
  AppCategory('transport', 'Perjalanan', Icons.flight, _duoPurple),
  AppCategory('accommodation', 'Penginapan', Icons.hotel, _duoRed),
  AppCategory('activity', 'Aktivitas', Icons.hiking, _duoGreen),
  AppCategory('other', 'Lainnya', Icons.event_note, _duoSlate),
];

const documentCategories = <AppCategory>[
  AppCategory('flight', 'Tiket Transport', Icons.confirmation_number, _duoBlue),
  AppCategory('hotel', 'Voucher Hotel', Icons.hotel, _duoPurple),
  AppCategory('passport', 'Paspor / ID', Icons.badge, _duoGreen),
  AppCategory('ticket', 'Tiket Wisata', Icons.attractions, _duoOrange),
  AppCategory('insurance', 'Asuransi', Icons.health_and_safety, _duoRed),
  AppCategory('other', 'Lainnya', Icons.description, _duoSlate),
];

AppCategory categoryOf(List<AppCategory> list, String key) =>
    list.firstWhere((c) => c.key == key, orElse: () => list.last);

const travelStyles = <String>[
  'Santai',
  'Padat & Eksplor',
  'Kuliner',
  'Petualangan',
  'Keluarga',
  'Hemat',
];

const journalMoods = <String>['🤩', '😍', '😊', '😌', '😴'];

/// Template checklist berdasarkan jenis perjalanan.
const checklistTemplates = <String, List<String>>{
  'Umum': [
    'KTP / Identitas diri',
    'Tiket & bukti booking',
    'Dompet, kartu & uang tunai',
    'Ponsel & charger',
    'Power bank',
    'Pakaian secukupnya',
    'Perlengkapan mandi',
    'Obat-obatan pribadi',
    'Payung / jas hujan',
  ],
  'Pantai': [
    'Baju renang / pakaian pantai',
    'Sunscreen SPF 50+',
    'Kacamata hitam & topi lebar',
    'Sandal pantai',
    'Dry bag anti-air',
    'Casing HP waterproof',
    'Handuk microfiber cepat kering',
    'Aloe vera / after-sun gel',
  ],
  'Gunung': [
    'Jaket tebal / windbreaker',
    'Sepatu trekking & kaos kaki tebal',
    'Senter / headlamp + baterai cadangan',
    'Sarung tangan & kupluk hangat',
    'Jas hujan / ponco',
    'Botol minum / termos air hangat',
    'P3K, plester & obat ketinggian',
    'Masker debu / buff',
  ],
  'Luar Negeri': [
    'Paspor (masa berlaku > 6 bulan)',
    'Visa / dokumen imigrasi',
    'Adaptor colokan universal',
    'eSIM / kartu SIM roaming',
    'Asuransi perjalanan internasional',
    'Uang tunai mata uang lokal & kartu kredit',
    'Salinan digital paspor & tiket',
    'Pulpen (isi kartu kedatangan)',
  ],
  'Keluarga': [
    'Camilan & botol minum anak',
    'Tisu basah & hand sanitizer',
    'Pakaian ganti cadangan ekstra',
    'Obat demam & P3K anak',
    'Mainan kecil / buku aktivitas',
    'Stroller lipat / gendongan',
  ],
};

const defaultChecklist = <String>[
  'KTP / Identitas diri',
  'Tiket & bukti booking',
  'Dompet, kartu & uang tunai',
  'Ponsel & charger',
  'Power bank',
  'Pakaian secukupnya',
  'Perlengkapan mandi',
  'Obat-obatan pribadi',
  'Kacamata hitam & sunscreen',
  'Payung / jas hujan',
  'Asuransi perjalanan',
];
