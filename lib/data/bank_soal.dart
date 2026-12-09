import '../core/fisher_yates_shuffle.dart';
import '../core/fsm_controller.dart';

class BankSoal {
  static const List<String> islandNames = [
    'Aqidah',
    'Thaharah',
    'Shalat Fardhu',
    'Jenazah',
    'Zakat',
    'Puasa Ramadhan',
  ];

  static const List<List<String>> stageTitles = [
    ['Dua Kalimat Syahadat', 'Rukun Islam', 'Rukun Iman', 'Ujian Pulau 1'],
    [
      'Pengenalan Najis',
      'Simulasi Wudhu',
      'Studi Kasus Najis',
      'Ujian Pulau 2'
    ],
    ['Bacaan Dasar', 'Simulasi Shalat', 'Pembatal Shalat', 'Ujian Pulau 3'],
    ['Niat & Doa', 'Memandikan Jenazah', 'Mengafani Jenazah', 'Ujian Pulau 4'],
    ['Susun Doa', 'Tebak Arti', 'Adab Harian', 'Ujian Pulau 5'],
    [
      'Evaluasi Dasar',
      'Evaluasi Lanjutan',
      'Evaluasi Komprehensif',
      'Ujian Akhir'
    ],
  ];

  static const List<String> badgeNames = [
    'Santri Ahli\nAqidah',
    'Ahli Thaharah\n& Bersuci',
    'Santri Taat\nShalat',
    'Peduli Fardhu\nKifayah',
    'Dermawan\nTaat Zakat',
    'Pejuang Puasa\nRamadhan',
  ];

  static String islandName(int pulauId) =>
      islandNames[(pulauId - 1).clamp(0, islandNames.length - 1)];

  static String stageTitle(int pulauId, int tahap) =>
      stageTitles[(pulauId - 1).clamp(0, stageTitles.length - 1)]
          [(tahap - 1).clamp(0, 3)];

  static String badgeName(int pulauId) =>
      badgeNames[(pulauId - 1).clamp(0, badgeNames.length - 1)];

  static const Map<int, List<String>> urutanRukunPerBab = {
    1: ['Syahadat', 'Mendirikan Shalat', 'Menunaikan Zakat', 'Puasa Ramadhan', 'Haji ke Baitullah'],
    2: ['Niat', 'Membasuh Wajah', 'Membasuh Kedua Tangan hingga Siku', 'Mengusap Sebagian Kepala', 'Membasuh Kedua Kaki hingga Mata Kaki', 'Tertib'],
    3: ['Niat', 'Takbiratul Ihram', 'Membaca Al-Fatihah', 'Rukuk', "I'tidal", 'Sujud Dua Kali', 'Duduk di Antara Dua Sujud', 'Tasyahud Akhir', 'Salam'],
    4: ['Memandikan Jenazah', 'Mengafani Jenazah', 'Menyalatkan Jenazah', 'Memakamkan Jenazah'],
    5: ['Menghitung Nisab dan Haul', 'Membaca Niat Zakat', 'Menyerahkan Zakat kepada Mustahik'],
    6: ['Niat di Malam Hari', 'Makan Sahur', 'Menahan Diri dari Fajar hingga Maghrib', 'Berbuka Saat Maghrib'],
  };

  static List<String> urutanRukun(int bab) =>
      urutanRukunPerBab[bab] ?? <String>[];

  static final List<Map<String, dynamic>> bank = [
    // Pulau 1 - Pondasi Islam (Bab 1: Aqidah)
    {
      'id': 'bab1_01',
      'pulauId': 1,
      'tahap': 1,
      'pertanyaan': 'Apa rukun Islam pertama?',
      'opsi': ['Syahadat', 'Shalat', 'Zakat', 'Puasa'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab1_02',
      'pulauId': 1,
      'tahap': 1,
      'pertanyaan': 'Berapa jumlah rukun Islam?',
      'opsi': ['3', '4', '5', '6'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab1_03',
      'pulauId': 1,
      'tahap': 1,
      'pertanyaan': 'Apa arti syahadat?',
      'opsi': ['Bersaksi', 'Berdoa', 'Bersedekah', 'Berpuasa'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab1_04',
      'pulauId': 1,
      'tahap': 1,
      'pertanyaan': 'Rukun Islam kedua adalah?',
      'opsi': ['Zakat', 'Puasa', 'Shalat', 'Haji'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab1_05',
      'pulauId': 1,
      'tahap': 1,
      'pertanyaan': 'Rukun Islam ketiga adalah?',
      'opsi': ['Shalat', 'Zakat', 'Haji', 'Syahadat'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab1_06',
      'pulauId': 1,
      'tahap': 1,
      'pertanyaan': 'Rukun Islam keempat adalah?',
      'opsi': ['Zakat', 'Puasa', 'Haji', 'Shalat'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab1_07',
      'pulauId': 1,
      'tahap': 1,
      'pertanyaan': 'Rukun Islam kelima adalah?',
      'opsi': ['Zakat', 'Puasa', 'Haji', 'Shalat'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab1_08',
      'pulauId': 1,
      'tahap': 2,
      'pertanyaan': 'Berapa jumlah rukun iman?',
      'opsi': ['5', '6', '7', '8'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab1_09',
      'pulauId': 1,
      'tahap': 2,
      'pertanyaan': 'Rukun iman pertama adalah iman kepada?',
      'opsi': ['Malaikat', 'Allah', 'Kitab', 'Hari Akhir'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab1_10',
      'pulauId': 1,
      'tahap': 2,
      'pertanyaan': 'Rukun iman kedua adalah iman kepada?',
      'opsi': ['Allah', 'Malaikat', 'Kitab', 'Rasul'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab1_11',
      'pulauId': 1,
      'tahap': 2,
      'pertanyaan': 'Rukun iman ketiga adalah iman kepada?',
      'opsi': ['Malaikat', 'Kitab', 'Rasul', 'Takdir'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab1_12',
      'pulauId': 1,
      'tahap': 2,
      'pertanyaan': 'Rukun iman keempat adalah iman kepada?',
      'opsi': ['Kitab', 'Rasul', 'Takdir', 'Hari Akhir'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab1_13',
      'pulauId': 1,
      'tahap': 2,
      'pertanyaan': 'Rukun iman keenam adalah iman kepada?',
      'opsi': ['Rasul', 'Kitab', 'Takdir', 'Hari Akhir'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab1_14',
      'pulauId': 1,
      'tahap': 3,
      'pertanyaan': 'Kitab yang diturunkan kepada Nabi Muhammad SAW adalah?',
      'opsi': ['Taurat', 'Zabur', 'Injil', 'Al-Qur\'an'],
      'jawabanBenar': 3
    },
    {
      'id': 'bab1_15',
      'pulauId': 1,
      'tahap': 3,
      'pertanyaan': 'Kitab Taurat diturunkan kepada nabi?',
      'opsi': ['Isa', 'Musa', 'Daud', 'Ibrahim'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab1_16',
      'pulauId': 1,
      'tahap': 3,
      'pertanyaan': 'Kitab Zabur diturunkan kepada nabi?',
      'opsi': ['Musa', 'Daud', 'Isa', 'Nuh'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab1_17',
      'pulauId': 1,
      'tahap': 3,
      'pertanyaan': 'Kitab Injil diturunkan kepada nabi?',
      'opsi': ['Musa', 'Daud', 'Isa', 'Nuh'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab1_18',
      'pulauId': 1,
      'tahap': 3,
      'pertanyaan': 'Siapa nabi terakhir yang diutus Allah?',
      'opsi': ['Isa', 'Musa', 'Muhammad', 'Ibrahim'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab1_19',
      'pulauId': 1,
      'tahap': 3,
      'pertanyaan': 'Malaikat yang membawa wahyu adalah?',
      'opsi': ['Mikail', 'Jibril', 'Israfil', 'Izrail'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab1_20',
      'pulauId': 1,
      'tahap': 3,
      'pertanyaan': 'Malaikat yang membagi rezeki adalah?',
      'opsi': ['Jibril', 'Mikail', 'Israfil', 'Izrail'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab1_21',
      'pulauId': 1,
      'tahap': 4,
      'pertanyaan': 'Malaikat yang mencabut nyawa adalah?',
      'opsi': ['Jibril', 'Mikail', 'Israfil', 'Izrail'],
      'jawabanBenar': 3
    },
    {
      'id': 'bab1_22',
      'pulauId': 1,
      'tahap': 4,
      'pertanyaan': 'Malaikat yang meniup sangkakala adalah?',
      'opsi': ['Jibril', 'Mikail', 'Israfil', 'Izrail'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab1_23',
      'pulauId': 1,
      'tahap': 4,
      'pertanyaan': 'Iman kepada qada dan qadar termasuk iman kepada?',
      'opsi': ['Takdir', 'Rasul', 'Kitab', 'Malaikat'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab1_24',
      'pulauId': 1,
      'tahap': 4,
      'pertanyaan': 'Berapa jumlah nabi dan rasul yang wajib kita ketahui?',
      'opsi': ['10', '20', '25', '30'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab1_25',
      'pulauId': 1,
      'tahap': 4,
      'pertanyaan': 'Hari pembalasan amal manusia disebut?',
      'opsi': ['Yaumul Hisab', 'Yaumul Jumat', 'Yaumul Arafah', 'Yaumul Tasyrik'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab1_26',
      'pulauId': 1,
      'tahap': 1,
      'pertanyaan': 'Makna kalimat tauhid adalah?',
      'opsi': ['Tidak ada tuhan selain Allah', 'Allah adalah satu', 'Muhammad rasul Allah', 'Shalat wajib'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab1_27',
      'pulauId': 1,
      'tahap': 1,
      'pertanyaan': 'Tanda baligh pertama bagi laki-laki dan perempuan adalah?',
      'opsi': ['Umur 15 tahun', 'Mimpi basah', 'Haid', 'Berbulu kemaluan'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab1_28',
      'pulauId': 1,
      'tahap': 1,
      'pertanyaan': 'Tanda baligh kedua adalah?',
      'opsi': ['Umur 15 tahun', 'Mimpi basah', 'Haid', 'Berbulu kemaluan'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab1_29',
      'pulauId': 1,
      'tahap': 1,
      'pertanyaan': 'Tanda baligh ketiga bagi perempuan adalah?',
      'opsi': ['Umur 15 tahun', 'Mimpi basah', 'Haid', 'Berbulu kemaluan'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab1_30',
      'pulauId': 1,
      'tahap': 2,
      'pertanyaan': 'Syahadat pertama adalah?',
      'opsi': ['Laa ilaaha illallah', 'Ashhadu anna Muhammadar Rasuulullaah', 'Bismillah', 'Subhanallah'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab1_31',
      'pulauId': 1,
      'tahap': 2,
      'pertanyaan': 'Syahadat kedua adalah?',
      'opsi': ['Laa ilaaha illallah', 'Ashhadu anna Muhammadar Rasuulullaah', 'Bismillah', 'Subhanallah'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab1_32',
      'pulauId': 1,
      'tahap': 2,
      'pertanyaan': 'Iman kepada Allah berarti?',
      'opsi': ['Meyakini Allah ada dan Maha Esa', 'Menyembah berhala', 'Menyembah nabi', 'Menyembah malaikat'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab1_33',
      'pulauId': 1,
      'tahap': 2,
      'pertanyaan': 'Iman kepada Hari Akhir berarti?',
      'opsi': ['Meyakini Kiamat akan terjadi', 'Menyembah matahari', 'Menyembah bulan', 'Menyembah bintang'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab1_34',
      'pulauId': 1,
      'tahap': 3,
      'pertanyaan': 'Iman kepada takdir berarti?',
      'opsi': ['Meyakini segala sesuatu dari kehendak Allah', 'Menyembah takdir', 'Menyembah nasib', 'Menyembah keberuntungan'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab1_35',
      'pulauId': 1,
      'tahap': 3,
      'pertanyaan': 'Iman kepada Kitab Allah berarti?',
      'opsi': ['Meyakini Allah menurunkan kitab suci', 'Menyembah kitab', 'Membakar kitab', 'Membuang kitab'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab1_36',
      'pulauId': 1,
      'tahap': 3,
      'pertanyaan': 'Nabi Isa dikenal dengan julukan?',
      'opsi': ['Kalimatullah', 'Ruhullah', 'Keduanya benar', 'Tidak ada'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab1_37',
      'pulauId': 1,
      'tahap': 3,
      'pertanyaan': 'Malaikat Israfil memiliki tugas?',
      'opsi': ['Meniup sangkakala', 'Mencabut nyawa', 'Membawa wahyu', 'Membagi rezeki'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab1_38',
      'pulauId': 1,
      'tahap': 4,
      'pertanyaan': 'Iman kepada rasul berarti?',
      'opsi': ['Meyakini dan mengikuti ajaran rasul', 'Menyembah rasul', 'Membuat patung rasul', 'Mengabaikan rasul'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab1_39',
      'pulauId': 1,
      'tahap': 4,
      'pertanyaan': 'Apa yang dimaksud dengan taklif?',
      'opsi': ['Wajibnya melaksanakan kewajiban agama', 'Makan dan minum', 'Tidur siang', 'Bermain-main'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab1_40',
      'pulauId': 1,
      'tahap': 4,
      'pertanyaan': 'Salah satu yang bukan rukun iman adalah?',
      'opsi': ['Iman kepada Allah', 'Iman kepada Malaikat', 'Iman kepada Kitab', 'Iman kepada Bencana'],
      'jawabanBenar': 3
    },
    // Pulau 2 - Thaharah (Bab 2: Thaharah)
    {
      'id': 'bab2_01',
      'pulauId': 2,
      'tahap': 1,
      'pertanyaan': 'Air suci disebut?',
      'opsi': ['Ma thahur', 'Ma mutlaq', 'Ma mubah', 'Ma makruh'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab2_02',
      'pulauId': 2,
      'tahap': 1,
      'pertanyaan': 'Thaharah artinya?',
      'opsi': ['Bersuci', 'Berpuasa', 'Bermain', 'Berjalan'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab2_03',
      'pulauId': 2,
      'tahap': 1,
      'pertanyaan': 'Rukun wudhu yang pertama adalah?',
      'opsi': ['Niat', 'Membasuh muka', 'Membasuh tangan', 'Mengusap kepala'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab2_04',
      'pulauId': 2,
      'tahap': 1,
      'pertanyaan': 'Bagian tubuh yang terkena najis harus?',
      'opsi': ['Dibiarkan', 'Dicuci', 'Ditutup saja', 'Dianggap suci'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab2_05',
      'pulauId': 2,
      'tahap': 1,
      'pertanyaan': 'Najis ringan (mukhaffafah) contohnya?',
      'opsi': ['Air kencing bayi', 'Darah', 'Kotoran', 'Najis berat'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab2_06',
      'pulauId': 2,
      'tahap': 2,
      'pertanyaan': 'Najis berat (mughallazhah) disucikan dengan?',
      'opsi': ['Dibasuh 7 kali, salah satunya dengan tanah/debu', 'Air 3 kali', 'Tanah saja', 'Api'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab2_07',
      'pulauId': 2,
      'tahap': 2,
      'pertanyaan': 'Wudhu batal jika?',
      'opsi': ['Berkedip', 'Buang air kecil', 'Makan', 'Minum'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab2_08',
      'pulauId': 2,
      'tahap': 2,
      'pertanyaan': 'Rukun wudhu kedua adalah?',
      'opsi': ['Niat', 'Membasuh wajah', 'Membasuh kaki', 'Mengusap kepala'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab2_09',
      'pulauId': 2,
      'tahap': 2,
      'pertanyaan': 'Air yang digunakan wudhu harus?',
      'opsi': ['Berwarna', 'Harum', 'Bersih dan suci', 'Mengandung sabun'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab2_10',
      'pulauId': 2,
      'tahap': 2,
      'pertanyaan': 'Wudhu dapat dilakukan ulang jika?',
      'opsi': ['Haus', 'Lupa', 'Sudah batal', 'Letih'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab2_11',
      'pulauId': 2,
      'tahap': 3,
      'pertanyaan': 'Najis sedang (mutawassithah) dibersihkan dengan?',
      'opsi': [
        'Air 7 kali',
        'Air hingga hilang warna/bau/rasa',
        'Tanah',
        'Api'
      ],
      'jawabanBenar': 1
    },
    {
      'id': 'bab2_12',
      'pulauId': 2,
      'tahap': 3,
      'pertanyaan': 'Air yang suci dan menyucikan disebut?',
      'opsi': ['Ma mutlaq', 'Ma thahur', 'Ma mubah', 'Ma makruh'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab2_13',
      'pulauId': 2,
      'tahap': 3,
      'pertanyaan':
          'Cara menyucikan najis ringan pada bayi laki-laki yang hanya minum ASI?',
      'opsi': ['Basuh 7 kali', 'Perpercikkan air', 'Campur tanah', 'Bakar'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab2_14',
      'pulauId': 2,
      'tahap': 3,
      'pertanyaan': 'Benda yang disentuh basah anjing termasuk najis?',
      'opsi': ['Ringan', 'Sedang', 'Berat', 'Tidak najis'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab2_15',
      'pulauId': 2,
      'tahap': 3,
      'pertanyaan': 'Membersihkan najis dilakukan sebelum?',
      'opsi': ['Tidur', 'Shalat', 'Makan', 'Bermain'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab2_16',
      'pulauId': 2,
      'tahap': 4,
      'pertanyaan': 'Buang angin membatalkan wudhu?',
      'opsi': ['Ya', 'Tidak', 'Kadang', 'Tergantung'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab2_17',
      'pulauId': 2,
      'tahap': 4,
      'pertanyaan': 'Hilang akal karena pingsan membatalkan wudhu?',
      'opsi': ['Ya', 'Tidak', 'Kadang', 'Tergantung'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab2_18',
      'pulauId': 2,
      'tahap': 4,
      'pertanyaan':
          'Wudhu tetap sah setelah berjalan lama jika tidak ada hadas?',
      'opsi': ['Ya', 'Tidak', 'Kadang', 'Harus setiap jam'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab2_19',
      'pulauId': 2,
      'tahap': 4,
      'pertanyaan': 'Menyentuh kulit anjing yang kering membatalkan wudhu?',
      'opsi': ['Ya', 'Tidak', 'Kadang', 'Selalu'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab2_20',
      'pulauId': 2,
      'tahap': 4,
      'pertanyaan': 'Wudhu dengan air berbau sabun sah?',
      'opsi': ['Ya', 'Tidak', 'Kadang', 'Hanya malam'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab2_21',
      'pulauId': 2,
      'tahap': 1,
      'pertanyaan': 'Rukun wudhu ketiga adalah?',
      'opsi': ['Niat', 'Membasuh wajah', 'Membasuh tangan hingga siku', 'Mengusap kepala'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab2_22',
      'pulauId': 2,
      'tahap': 1,
      'pertanyaan': 'Rukun wudhu keempat adalah?',
      'opsi': ['Niat', 'Membasuh wajah', 'Membasuh tangan', 'Mengusap sebagian kepala'],
      'jawabanBenar': 3
    },
    {
      'id': 'bab2_23',
      'pulauId': 2,
      'tahap': 1,
      'pertanyaan': 'Rukun wudhu kelima adalah?',
      'opsi': ['Membasuh wajah', 'Membasuh kaki hingga mata kaki', 'Mengusap kepala', 'Niat'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab2_24',
      'pulauId': 2,
      'tahap': 1,
      'pertanyaan': 'Rukun wudhu keenam adalah?',
      'opsi': ['Niat', 'Tertib', 'Membasuh tangan', 'Mengusap kepala'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab2_25',
      'pulauId': 2,
      'tahap': 2,
      'pertanyaan': 'Air sedikit (kurang dari 2 kulah) menjadi najis jika?',
      'opsi': ['Terkena najis', 'Berubah warna', 'Berubah bau', 'Semua benar'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab2_26',
      'pulauId': 2,
      'tahap': 2,
      'pertanyaan': 'Air banyak (2 kulah atau lebih) menjadi najis jika?',
      'opsi': ['Berubah warna, bau, atau rasa', 'Terkena najis sedikit', 'Dibiarkan lama', 'Diubah warna'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab2_27',
      'pulauId': 2,
      'tahap': 3,
      'pertanyaan': 'Tayamum dilakukan menggunakan?',
      'opsi': ['Tanah suci', 'Air', 'Api', 'Angin'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab2_28',
      'pulauId': 2,
      'tahap': 3,
      'pertanyaan': 'Mandi wajib wajib dilakukan jika?',
      'opsi': ['Junub', 'Hadir', 'Sakit', 'Lapar'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab2_29',
      'pulauId': 2,
      'tahap': 3,
      'pertanyaan': 'Pembatal wudhu karena?',
      'opsi': ['Kencing', 'Tidur nyenyak', 'Sentuhan bukan mahram', 'Semua benar'],
      'jawabanBenar': 3
    },
    {
      'id': 'bab2_30',
      'pulauId': 2,
      'tahap': 3,
      'pertanyaan': 'Air thahur adalah air yang?',
      'opsi': ['Suci dan menyucikan', 'Berwarna', 'Berbau', 'Berasa'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab2_31',
      'pulauId': 2,
      'tahap': 4,
      'pertanyaan': 'Wudhu batal jika keluar sesuatu dari?',
      'opsi': ['Qubul atau dubur', 'Mata', 'Telinga', 'Hidung'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab2_32',
      'pulauId': 2,
      'tahap': 4,
      'pertanyaan': 'Berhadits kecil adalah?',
      'opsi': ['Kencing, kentut, buang air besar', 'Makan', 'Minum', 'Tidur'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab2_33',
      'pulauId': 2,
      'tahap': 4,
      'pertanyaan': 'Berhadits besar adalah?',
      'opsi': ['Junub, haid, nifas', 'Kencing', 'Kentut', 'Makan'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab2_34',
      'pulauId': 2,
      'tahap': 4,
      'pertanyaan': 'Mandi wajib wajib untuk?',
      'opsi': ['Junub, haid, nifas', 'Sakit', 'Lapar', 'Lelah'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab2_35',
      'pulauId': 2,
      'tahap': 4,
      'pertanyaan': 'Najis mughallazhah contohnya?',
      'opsi': ['Anjing dan babi', 'Kotoran', 'Darah', 'Keringat'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab2_36',
      'pulauId': 2,
      'tahap': 1,
      'pertanyaan': 'Syarat wudhu pertama adalah?',
      'opsi': ['Islam', 'Suci dari najis', 'Menutup aurat', 'Menghadap kiblat'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab2_37',
      'pulauId': 2,
      'tahap': 1,
      'pertanyaan': 'Syarat wudhu kedua adalah?',
      'opsi': ['Islam', 'Tamyiz', 'Suci dari hadats', 'Bersih dari penghalang'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab2_38',
      'pulauId': 2,
      'tahap': 1,
      'pertanyaan': 'Syarat wudhu ketiga adalah?',
      'opsi': ['Islam', 'Tamyiz', 'Suci dari haid dan nifas', 'Bersih dari penghalang'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab2_39',
      'pulauId': 2,
      'tahap': 1,
      'pertanyaan': 'Syarat wudhu keempat adalah?',
      'opsi': ['Islam', 'Tamyiz', 'Suci dari hadats', 'Bersih dari penghalang air ke kulit'],
      'jawabanBenar': 3
    },
    {
      'id': 'bab2_40',
      'pulauId': 2,
      'tahap': 1,
      'pertanyaan': 'Wudhu membersihkan seseorang dari?',
      'opsi': ['Hadas kecil', 'Hadas besar', 'Najis berat', 'Najis sedang'],
      'jawabanBenar': 0
    },
    // Pulau 3 - Shalat (Bab 3: Shalat Fardhu)
    {
      'id': 'bab3_01',
      'pulauId': 3,
      'tahap': 1,
      'pertanyaan': 'Syarat sah shalat salah satunya?',
      'opsi': ['Makan', 'Tidur', 'Suci', 'Bermain'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab3_02',
      'pulauId': 3,
      'tahap': 1,
      'pertanyaan': 'Gerakan setelah takbir adalah?',
      'opsi': ['Rukuk', 'Sujud', 'Bacaan', 'Salam'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab3_03',
      'pulauId': 3,
      'tahap': 1,
      'pertanyaan': 'Menghadap kiblat termasuk?',
      'opsi': ['Syarat sah shalat', 'Sunnah', 'Larangan', 'Permainan'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_04',
      'pulauId': 3,
      'tahap': 1,
      'pertanyaan': 'Menutup aurat termasuk?',
      'opsi': ['Syarat sah shalat', 'Sunnah', 'Larangan', 'Tidak penting'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_05',
      'pulauId': 3,
      'tahap': 1,
      'pertanyaan': 'Shalat wajib dimulai setelah masuk waktunya?',
      'opsi': ['Ya', 'Tidak', 'Kadang', 'Sebelum waktu'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_06',
      'pulauId': 3,
      'tahap': 2,
      'pertanyaan': 'Shalat batal jika?',
      'opsi': ['Khusyuk', 'Berbicara', 'Niat', 'Tuma\'ninah'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab3_07',
      'pulauId': 3,
      'tahap': 2,
      'pertanyaan': 'Jumlah rakaat shalat Maghrib?',
      'opsi': ['2', '3', '4', '5'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab3_08',
      'pulauId': 3,
      'tahap': 2,
      'pertanyaan': 'Jumlah rakaat shalat Subuh?',
      'opsi': ['1', '2', '3', '4'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab3_09',
      'pulauId': 3,
      'tahap': 2,
      'pertanyaan': 'Bacaan yang wajib dibaca setiap rakaat?',
      'opsi': ['Al-Fatihah', 'Al-Kautsar', 'Al-Ikhlas', 'Al-Falaq'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_10',
      'pulauId': 3,
      'tahap': 2,
      'pertanyaan': 'Thuma\'ninah artinya?',
      'opsi': ['Tenang sejenak', 'Berlari', 'Berbicara', 'Mendengar'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_11',
      'pulauId': 3,
      'tahap': 3,
      'pertanyaan': 'Shalat fardhu wajib berapa kali sehari?',
      'opsi': ['3', '4', '5', '6'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab3_12',
      'pulauId': 3,
      'tahap': 3,
      'pertanyaan': 'Takbiratul Ihram dilakukan dengan?',
      'opsi': ['Mengangkat tangan', 'Menunduk', 'Duduk', 'Sujud'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_13',
      'pulauId': 3,
      'tahap': 3,
      'pertanyaan': 'Gerakan membungkukkan badan disebut?',
      'opsi': ['Rukuk', 'Sujud', 'I\'tidal', 'Tasyahud'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_14',
      'pulauId': 3,
      'tahap': 3,
      'pertanyaan': 'Duduk di antara dua sujud disebut?',
      'opsi': ['Tawarruk', 'Iftirasy', 'Rukuk', 'I\'tidal'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab3_15',
      'pulauId': 3,
      'tahap': 3,
      'pertanyaan': 'Salam dilakukan dengan menoleh ke?',
      'opsi': ['Kiri saja', 'Kanan saja', 'Kanan dan kiri', 'Depan'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab3_16',
      'pulauId': 3,
      'tahap': 4,
      'pertanyaan': 'Rukuk dilakukan dengan?',
      'opsi': ['Berdiri', 'Menunduk', 'Duduk', 'Sujud'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab3_17',
      'pulauId': 3,
      'tahap': 4,
      'pertanyaan': 'Sujud dilakukan berapa kali dalam satu rakaat?',
      'opsi': ['1', '2', '3', '4'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab3_18',
      'pulauId': 3,
      'tahap': 4,
      'pertanyaan': 'I\'tidal artinya?',
      'opsi': ['Bangun tegak', 'Duduk', 'Sujud', 'Menunduk'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_19',
      'pulauId': 3,
      'tahap': 4,
      'pertanyaan': 'Duduk tasyahud akhir disebut?',
      'opsi': ['Iftirasy', 'Tawarruk', 'Rukuk', 'Sujud'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab3_20',
      'pulauId': 3,
      'tahap': 4,
      'pertanyaan': 'Shalat batal jika?',
      'opsi': ['Berdiri', 'Membaca Al-Fatihah', 'Buang angin', 'Thuma\'ninah'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab3_21',
      'pulauId': 3,
      'tahap': 1,
      'pertanyaan': 'Syarat sah shalat ke-6 adalah?',
      'opsi': ['Mengetahui kefardhuan shalat', 'Makan', 'Minum', 'Tidur'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_22',
      'pulauId': 3,
      'tahap': 1,
      'pertanyaan': 'Syarat sah shalat ke-7 adalah?',
      'opsi': ['Tidak meyakini rukun shalat sebagai sunnah', 'Makan', 'Minum', 'Tidur'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_23',
      'pulauId': 3,
      'tahap': 1,
      'pertanyaan': 'Syarat sah shalat ke-8 adalah?',
      'opsi': ['Menjauhi hal yang membatalkan shalat', 'Makan', 'Minum', 'Tidur'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_24',
      'pulauId': 3,
      'tahap': 2,
      'pertanyaan': 'Pembatal shalat salah satunya?',
      'opsi': ['Berhadats', 'Khusyuk', 'Niat', 'Tuma\'ninah'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_25',
      'pulauId': 3,
      'tahap': 2,
      'pertanyaan': 'Pembatal shalat karena?',
      'opsi': ['Terkena najis', 'Berdiri', 'Membaca Al-Fatihah', 'Tuma\'ninah'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_26',
      'pulauId': 3,
      'tahap': 2,
      'pertanyaan': 'Pembatal shalat karena?',
      'opsi': ['Terbuka aurat', 'Berdiri', 'Membaca Al-Fatihah', 'Tuma\'ninah'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_27',
      'pulauId': 3,
      'tahap': 2,
      'pertanyaan': 'Pembatal shalat karena?',
      'opsi': ['Berbicara sengaja', 'Berdiri', 'Membaca Al-Fatihah', 'Tuma\'ninah'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_28',
      'pulauId': 3,
      'tahap': 3,
      'pertanyaan': '17 rukun shalat pertama adalah?',
      'opsi': ['Niat', 'Takbir', 'Rukuk', 'Sujud'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_29',
      'pulauId': 3,
      'tahap': 3,
      'pertanyaan': 'Takbiratul Ihram adalah?',
      'opsi': ['Allahu Akbar', 'Bismillah', 'Alhamdulillah', 'Subhanallah'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_30',
      'pulauId': 3,
      'tahap': 3,
      'pertanyaan': 'Qiyam dalam shalat adalah?',
      'opsi': ['Berdiri', 'Duduk', 'Sujud', 'Rukuk'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_31',
      'pulauId': 3,
      'tahap': 3,
      'pertanyaan': 'I\'tidal adalah?',
      'opsi': ['Bangun dari rukuk', 'Sujud', 'Duduk', 'Salam'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_32',
      'pulauId': 3,
      'tahap': 4,
      'pertanyaan': 'Sujud dilakukan dengan?',
      'opsi': ['Tujuh anggota menyentuh lantai', 'Berdiri', 'Duduk', 'Rukuk'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_33',
      'pulauId': 3,
      'tahap': 4,
      'pertanyaan': 'Tasyahud akhir adalah?',
      'opsi': ['Attahiyaatu lillaah', 'Allahu Akbar', 'Bismillah', 'Subhanallah'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_34',
      'pulauId': 3,
      'tahap': 4,
      'pertanyaan': 'Shalawat Ibrahimiyyah adalah?',
      'opsi': ['Doa kepada Nabi Muhammad', 'Doa untuk diri sendiri', 'Doa untuk orang tua', 'Doa untuk teman'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_35',
      'pulauId': 3,
      'tahap': 4,
      'pertanyaan': 'Salam pertama diucapkan sambil?',
      'opsi': ['Menoleh ke kanan', 'Menoleh ke kiri', 'Duduk', 'Berdiri'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_36',
      'pulauId': 3,
      'tahap': 4,
      'pertanyaan': 'Salam kedua diucapkan sambil?',
      'opsi': ['Menoleh ke kiri', 'Menoleh ke kanan', 'Duduk', 'Berdiri'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab3_37',
      'pulauId': 3,
      'tahap': 1,
      'pertanyaan': 'Berapa jumlah rukun shalat?',
      'opsi': ['12', '14', '17', '20'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab3_38',
      'pulauId': 3,
      'tahap': 1,
      'pertanyaan': 'Berapa jumlah syarat sah shalat?',
      'opsi': ['6', '7', '8', '9'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab3_39',
      'pulauId': 3,
      'tahap': 2,
      'pertanyaan': 'Shalat Maghrib berapa rakaat?',
      'opsi': ['2', '3', '4', '5'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab3_40',
      'pulauId': 3,
      'tahap': 2,
      'pertanyaan': 'Shalat Isya berapa rakaat?',
      'opsi': ['2', '3', '4', '5'],
      'jawabanBenar': 2
    },
    // Pulau 4 - Jenazah (Bab 4: Penyelenggaraan Jenazah)
    {
      'id': 'bab4_01',
      'pulauId': 4,
      'tahap': 1,
      'pertanyaan': 'Kewajiban terhadap jenazah ada berapa?',
      'opsi': ['3', '4', '5', '6'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab4_02',
      'pulauId': 4,
      'tahap': 1,
      'pertanyaan': 'Kewajiban pertama terhadap jenazah adalah?',
      'opsi': ['Memakamkan', 'Memandikan', 'Mengafani', 'Menyalatkan'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab4_03',
      'pulauId': 4,
      'tahap': 1,
      'pertanyaan': 'Kewajiban kedua terhadap jenazah adalah?',
      'opsi': ['Memakamkan', 'Memandikan', 'Mengafani', 'Menyalatkan'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab4_04',
      'pulauId': 4,
      'tahap': 1,
      'pertanyaan': 'Kewajiban ketiga terhadap jenazah adalah?',
      'opsi': ['Memakamkan', 'Memandikan', 'Mengafani', 'Menyalatkan'],
      'jawabanBenar': 3
    },
    {
      'id': 'bab4_05',
      'pulauId': 4,
      'tahap': 1,
      'pertanyaan': 'Kewajiban keempat terhadap jenazah adalah?',
      'opsi': ['Memakamkan', 'Memandikan', 'Mengafani', 'Menyalatkan'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_06',
      'pulauId': 4,
      'tahap': 2,
      'pertanyaan': 'Memandikan jenazah dalam bahasa Arab adalah?',
      'opsi': ['Ghusluhu', 'Takfinuhu', 'Shalatu alayhi', 'Dafnuhu'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_07',
      'pulauId': 4,
      'tahap': 2,
      'pertanyaan': 'Mengafani jenazah dalam bahasa Arab adalah?',
      'opsi': ['Ghusluhu', 'Takfinuhu', 'Shalatu alayhi', 'Dafnuhu'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab4_08',
      'pulauId': 4,
      'tahap': 2,
      'pertanyaan': 'Menyalatkan jenazah dalam bahasa Arab adalah?',
      'opsi': ['Ghusluhu', 'Takfinuhu', 'Shalatu alayhi', 'Dafnuhu'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab4_09',
      'pulauId': 4,
      'tahap': 2,
      'pertanyaan': 'Memakamkan jenazah dalam bahasa Arab adalah?',
      'opsi': ['Ghusluhu', 'Takfinuhu', 'Shalatu alayhi', 'Dafnuhu'],
      'jawabanBenar': 3
    },
    {
      'id': 'bab4_10',
      'pulauId': 4,
      'tahap': 2,
      'pertanyaan': 'Cara paling sedikit memandikan jenazah adalah?',
      'opsi': ['Meratakan air ke seluruh tubuh', 'Menyiram 1 kali', 'Menggunakan sabun', 'Menggunakan parfum'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_11',
      'pulauId': 4,
      'tahap': 2,
      'pertanyaan': 'Cara sempurna memandikan jenazah mencakup?',
      'opsi': ['Membersihkan kotoran, mewudhukan, daun bidara, menyiram 3 kali', 'Hanya menyiram air', 'Hanya mengusap wajah', 'Hanya membersihkan wajah'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_12',
      'pulauId': 4,
      'tahap': 2,
      'pertanyaan': 'Daun yang digunakan untuk memandikan jenazah adalah?',
      'opsi': ['Daun bidara', 'Daun jeruk', 'Daun ketapang', 'Daun pandan'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_13',
      'pulauId': 4,
      'tahap': 2,
      'pertanyaan': 'Jumlah penyiraman jenazah yang sempurna adalah?',
      'opsi': ['1 kali', '2 kali', '3 kali', '4 kali'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab4_14',
      'pulauId': 4,
      'tahap': 3,
      'pertanyaan': 'Cara paling sedikit mengafani jenazah adalah?',
      'opsi': ['1 lapis kain yang menutup seluruh tubuh', '2 lapis kain', '3 lapis kain', '5 lapis kain'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_15',
      'pulauId': 4,
      'tahap': 3,
      'pertanyaan': 'Jumlah lapis kain kafan untuk laki-laki yang sempurna adalah?',
      'opsi': ['1 lapis', '2 lapis', '3 lapis', '5 lapis'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab4_16',
      'pulauId': 4,
      'tahap': 3,
      'pertanyaan': 'Jumlah lapis kain kafan untuk perempuan yang sempurna adalah?',
      'opsi': ['1 lapis', '2 lapis', '3 lapis', '5 lapis'],
      'jawabanBenar': 3
    },
    {
      'id': 'bab4_17',
      'pulauId': 4,
      'tahap': 3,
      'pertanyaan': 'Kain kafan harus?',
      'opsi': ['Bersih dan wangi', 'Kotor', 'Basah najis', 'Warna hitam'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_18',
      'pulauId': 4,
      'tahap': 3,
      'pertanyaan': 'Rukun shalat jenazah ada berapa?',
      'opsi': ['5', '6', '7', '8'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab4_19',
      'pulauId': 4,
      'tahap': 3,
      'pertanyaan': 'Rukun pertama shalat jenazah adalah?',
      'opsi': ['Takbir', 'Niat', 'Salam', 'Al-Fatihah'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab4_20',
      'pulauId': 4,
      'tahap': 3,
      'pertanyaan': 'Jumlah takbir dalam shalat jenazah adalah?',
      'opsi': ['2 kali', '3 kali', '4 kali', '5 kali'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab4_21',
      'pulauId': 4,
      'tahap': 3,
      'pertanyaan': 'Setelah takbir pertama dalam shalat jenazah dibaca?',
      'opsi': ['Al-Fatihah', 'Shalawat', 'Doa jenazah', 'Salam'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_22',
      'pulauId': 4,
      'tahap': 3,
      'pertanyaan': 'Setelah takbir kedua dalam shalat jenazah dibaca?',
      'opsi': ['Al-Fatihah', 'Shalawat Ibrahimiyyah', 'Doa jenazah', 'Salam'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab4_23',
      'pulauId': 4,
      'tahap': 3,
      'pertanyaan': 'Setelah takbir ketiga dalam shalat jenazah dibaca?',
      'opsi': ['Al-Fatihah', 'Shalawat', 'Doa untuk jenazah', 'Salam'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab4_24',
      'pulauId': 4,
      'tahap': 3,
      'pertanyaan': 'Setelah takbir keempat dalam shalat jenazah diucapkan?',
      'opsi': ['Al-Fatihah', 'Shalawat', 'Doa jenazah', 'Salam'],
      'jawabanBenar': 3
    },
    {
      'id': 'bab4_25',
      'pulauId': 4,
      'tahap': 4,
      'pertanyaan': 'Shalat jenazah dilakukan dalam posisi?',
      'opsi': ['Berdiri', 'Duduk', 'Sujud', 'Rukuk'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_26',
      'pulauId': 4,
      'tahap': 4,
      'pertanyaan': 'Jenazah dimakamkan menghadap arah?',
      'opsi': ['Kiblat', 'Matahari', 'Bulan', 'Bintang'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_27',
      'pulauId': 4,
      'tahap': 4,
      'pertanyaan': 'Liang kubur harus?',
      'opsi': ['Dalam dan lebar', 'Sempit dan dangkal', 'Di atas tanah', 'Di dalam air'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_28',
      'pulauId': 4,
      'tahap': 4,
      'pertanyaan': 'Shalat jenazah adalah kewajiban?',
      'opsi': ['Fardhu kifayah', 'Fardhu ain', 'Sunnah', 'Makruh'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_29',
      'pulauId': 4,
      'tahap': 4,
      'pertanyaan': 'Sebab dibolehkannya membongkar kubur adalah?',
      'opsi': ['Untuk memindahkan jenazah ke tempat yang lebih baik', 'Untuk mengambil harta jenazah', 'Untuk bermain di kubur', 'Untuk mencari harta karun'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_30',
      'pulauId': 4,
      'tahap': 4,
      'pertanyaan': 'Jenazah dibersihkan dari?',
      'opsi': ['Kotoran dan najis', 'Pakaian', 'Kafan', 'Parfum'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_31',
      'pulauId': 4,
      'tahap': 1,
      'pertanyaan': 'Mandi jenazah wajib untuk?',
      'opsi': ['Setiap Muslim yang meninggal', 'Hanya orang kaya', 'Hanya orang tua', 'Hanya anak kecil'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_32',
      'pulauId': 4,
      'tahap': 1,
      'pertanyaan': 'Jenazah dibungkus dengan?',
      'opsi': ['Kain kafan', 'Kain biasa', 'Kain warna-warni', 'Kain sutra'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_33',
      'pulauId': 4,
      'tahap': 1,
      'pertanyaan': 'Doa shalat jenazah adalah untuk?',
      'opsi': ['Memohon ampunan Allah untuk jenazah', 'Memohon harta', 'Memohon anak', 'Memohon sehat'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_34',
      'pulauId': 4,
      'tahap': 2,
      'pertanyaan': 'Pembawa jenazah ke kubur disebut?',
      'opsi': ['Pemakam', 'Pemandu', 'Pembawa jenazah', 'Pemula'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab4_35',
      'pulauId': 4,
      'tahap': 2,
      'pertanyaan': 'Setelah jenazah dimakamkan dianjurkan?',
      'opsi': ['Membaca doa untuk jenazah', 'Mengambil kain kafan kembali', 'Meninggalkan kubur segera', 'Bermain di kubur'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_36',
      'pulauId': 4,
      'tahap': 3,
      'pertanyaan': 'Shalat jenazah tidak ada?',
      'opsi': ['Rukuk dan sujud', 'Takbir', 'Salam', 'Niat'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_37',
      'pulauId': 4,
      'tahap': 3,
      'pertanyaan': 'Jenazah diletakkan dalam kubur dengan posisi?',
      'opsi': ['Miring menghadap kiblat', 'Berdiri', 'Duduk', 'Baring menghadap matahari'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_38',
      'pulauId': 4,
      'tahap': 3,
      'pertanyaan': 'Tutup kubur terbuat dari?',
      'opsi': ['Batu atau tanah liat', 'Kayu', 'Kaca', 'Plastik'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_39',
      'pulauId': 4,
      'tahap': 4,
      'pertanyaan': 'Kebangkitan akan terjadi di?',
      'opsi': ['Hari Kiamat', 'Hari Jumat', 'Hari Sabtu', 'Hari Minggu'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab4_40',
      'pulauId': 4,
      'tahap': 4,
      'pertanyaan': 'Memakamkan jenazah adalah kewajiban?',
      'opsi': ['Fardhu kifayah', 'Fardhu ain', 'Sunnah', 'Makruh'],
      'jawabanBenar': 0
    },
    // Pulau 5 - Zakat (Bab 5: Zakat)
    {
      'id': 'bab5_01',
      'pulauId': 5,
      'tahap': 1,
      'pertanyaan': 'Jenis harta wajib zakat ada berapa?',
      'opsi': ['4', '5', '6', '7'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab5_02',
      'pulauId': 5,
      'tahap': 1,
      'pertanyaan': 'Hewan ternak dalam bahasa Arab disebut?',
      'opsi': ['An\'am', 'Naqdain', 'Mu\'asyarat', 'Ma\'din'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_03',
      'pulauId': 5,
      'tahap': 1,
      'pertanyaan': 'Emas dan perak dalam bahasa Arab disebut?',
      'opsi': ['An\'am', 'Naqdain', 'Mu\'asyarat', 'Ma\'din'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab5_04',
      'pulauId': 5,
      'tahap': 1,
      'pertanyaan': 'Hasil pertanian dalam bahasa Arab disebut?',
      'opsi': ['An\'am', 'Naqdain', 'Mu\'asyarat', 'Ma\'din'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab5_05',
      'pulauId': 5,
      'tahap': 1,
      'pertanyaan': 'Harta perdagangan dalam bahasa Arab disebut?',
      'opsi': ['An\'am', 'Naqdain', 'Mu\'asyarat', 'Amwalut Tijarah'],
      'jawabanBenar': 3
    },
    {
      'id': 'bab5_06',
      'pulauId': 5,
      'tahap': 1,
      'pertanyaan': 'Harta temuan terpendam dalam bahasa Arab disebut?',
      'opsi': ['Rikaz', 'Ma\'din', 'Naqdain', 'An\'am'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_07',
      'pulauId': 5,
      'tahap': 1,
      'pertanyaan': 'Barang tambang dalam bahasa Arab disebut?',
      'opsi': ['Rikaz', 'Ma\'din', 'Naqdain', 'An\'am'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab5_08',
      'pulauId': 5,
      'tahap': 2,
      'pertanyaan': 'Contoh hewan ternak wajib zakat adalah?',
      'opsi': ['Unta, sapi, kambing', 'Anjing, babi', 'Kucing, ayam', 'Ikan, udang'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_09',
      'pulauId': 5,
      'tahap': 2,
      'pertanyaan': 'Emas wajib zakat jika sudah mencapai?',
      'opsi': ['85 gram', '50 gram', '100 gram', '200 gram'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_10',
      'pulauId': 5,
      'tahap': 2,
      'pertanyaan': 'Perak wajib zakat jika sudah mencapai?',
      'opsi': ['595 gram', '100 gram', '200 gram', '500 gram'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_11',
      'pulauId': 5,
      'tahap': 2,
      'pertanyaan': 'Hasil pertanian wajib zakat saat?',
      'opsi': ['Saat panen', 'Sebelum panen', 'Setiap bulan', 'Setiap tahun'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_12',
      'pulauId': 5,
      'tahap': 2,
      'pertanyaan': 'Kadar zakat harta perdagangan adalah?',
      'opsi': ['2,5%', '1%', '5%', '10%'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_13',
      'pulauId': 5,
      'tahap': 2,
      'pertanyaan': 'Zakat harta perdagangan juga disebut?',
      'opsi': ['Seperempat puluh', 'Setengah puluh', 'Satu puluh', 'Dua puluh'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_14',
      'pulauId': 5,
      'tahap': 2,
      'pertanyaan': 'Harta temuan terpendam (Rikaz) wajib dikeluarkan?',
      'opsi': ['20 persen (khums)', '2,5 persen', '10 persen', '50 persen'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_15',
      'pulauId': 5,
      'tahap': 2,
      'pertanyaan': 'Barang tambang (Ma\'din) wajib zakat?',
      'opsi': ['20 persen (khums)', '2,5 persen', '10 persen', '50 persen'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_16',
      'pulauId': 5,
      'tahap': 3,
      'pertanyaan': 'Penerima zakat disebut?',
      'opsi': ['Mustahik', 'Muzakki', 'Amil', 'Muallaf'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_17',
      'pulauId': 5,
      'tahap': 3,
      'pertanyaan': 'Orang yang membayar zakat disebut?',
      'opsi': ['Muzakki', 'Mustahik', 'Amil', 'Muallaf'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_18',
      'pulauId': 5,
      'tahap': 3,
      'pertanyaan': 'Zakat membersihkan harta dari?',
      'opsi': ['Kekirian', 'Kehilangan', 'Kerugian', 'Kemasuk'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_19',
      'pulauId': 5,
      'tahap': 3,
      'pertanyaan': 'Nisab adalah?',
      'opsi': ['Batas minimal harta wajib zakat', 'Jumlah zakat maksimal', 'Waktu bayar zakat', 'Tempat bayar zakat'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_20',
      'pulauId': 5,
      'tahap': 3,
      'pertanyaan': 'Haul adalah?',
      'opsi': ['Satu tahun penuh', 'Satu bulan', 'Satu hari', 'Satu minggu'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_21',
      'pulauId': 5,
      'tahap': 3,
      'pertanyaan': 'Zakat ditafsirkan sebagai?',
      'opsi': ['Bersih dan tumbuh', 'Kotor dan rusak', 'Hilang dan padam', 'Tidak berfaedah'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_22',
      'pulauId': 5,
      'tahap': 3,
      'pertanyaan': 'Harta perdagangan adalah barang yang?',
      'opsi': ['Disimpan untuk dijual kembali', 'Disimpan untuk dipakai sendiri', 'Dibuang', 'Dihasilkan sendiri'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_23',
      'pulauId': 5,
      'tahap': 3,
      'pertanyaan': 'Zakat wajib dikeluarkan setelah?',
      'opsi': ['Mencapai nisab dan haul', 'Hanya mencapai nisab', 'Hanya haul', 'Tidak perlu syarat'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_24',
      'pulauId': 5,
      'tahap': 4,
      'pertanyaan': 'Zakat dapat diberikan kepada?',
      'opsi': ['Fakir dan miskin', 'Orang kaya', 'Anak yang belum baligh', 'Hewan'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_25',
      'pulauId': 5,
      'tahap': 4,
      'pertanyaan': 'Amil dalam zakat adalah?',
      'opsi': ['Pengurus zakat', 'Penerima zakat', 'Pemberi zakat', 'Pengawal zakat'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_26',
      'pulauId': 5,
      'tahap': 4,
      'pertanyaan': 'Muallaf adalah?',
      'opsi': ['Orang baru masuk Islam', 'Orang tua Islam', 'Orang kafir', 'Orang murtad'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_27',
      'pulauId': 5,
      'tahap': 4,
      'pertanyaan': 'Riqab dalam zakat adalah?',
      'opsi': ['Budak yang akan dibebaskan', 'Orang sakit', 'Orang lapar', 'Orang tua'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_28',
      'pulauId': 5,
      'tahap': 4,
      'pertanyaan': 'Gharimin dalam zakat adalah?',
      'opsi': ['Orang yang berhutang', 'Orang kaya', 'Orang pelarian', 'Orang pengamen'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_29',
      'pulauId': 5,
      'tahap': 4,
      'pertanyaan': 'Fisabilillah dalam zakat adalah?',
      'opsi': ['Jalannya Allah', 'Jalannya hawa nafsu', 'Jalannya hidup', 'Jalannya mati'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_30',
      'pulauId': 5,
      'tahap': 4,
      'pertanyaan': 'Ibnu sabil dalam zakat adalah?',
      'opsi': ['Musafir yang habis uangnya', 'Orang yang di rumah', 'Orang yang bekerja', 'Orang yang belajar'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_31',
      'pulauId': 5,
      'tahap': 1,
      'pertanyaan': 'Unta termasuk jenis harta?',
      'opsi': ['An\'am', 'Naqdain', 'Mu\'asyarat', 'Ma\'din'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_32',
      'pulauId': 5,
      'tahap': 1,
      'pertanyaan': 'Sapi termasuk jenis harta?',
      'opsi': ['An\'am', 'Naqdain', 'Mu\'asyarat', 'Ma\'din'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_33',
      'pulauId': 5,
      'tahap': 1,
      'pertanyaan': 'Kambing termasuk jenis harta?',
      'opsi': ['An\'am', 'Naqdain', 'Mu\'asyarat', 'Ma\'din'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_34',
      'pulauId': 5,
      'tahap': 2,
      'pertanyaan': 'Contoh hasil pertanian yang wajib zakat adalah?',
      'opsi': ['Padi', 'Anjing', 'Batu', 'Bebek'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_35',
      'pulauId': 5,
      'tahap': 2,
      'pertanyaan': 'Hasil pertanian wajib zakat jika sudah mencapai?',
      'opsi': ['Wasaq (653 kg)', '1 kg', '100 gram', '1 ons'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_36',
      'pulauId': 5,
      'tahap': 2,
      'pertanyaan': 'Kadar zakat hasil pertanian yang disiram air adalah?',
      'opsi': ['10 persen', '5 persen', '20 persen', '2,5 persen'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_37',
      'pulauId': 5,
      'tahap': 3,
      'pertanyaan': 'Zakat Rikaz dikeluarkan segera setelah?',
      'opsi': ['Ditemukan', 'Setahun', 'Satu bulan', 'Satu minggu'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_38',
      'pulauId': 5,
      'tahap': 3,
      'pertanyaan': 'Zakat Ma\'din dikeluarkan setelah?',
      'opsi': ['Diekstraksi', 'Ditemukan', 'Disimpan', 'Dijual'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_39',
      'pulauId': 5,
      'tahap': 4,
      'pertanyaan': 'Zakat berfaedah untuk?',
      'opsi': ['Pemberi dan penerima', 'Hanya pemberi', 'Hanya penerima', 'Tidak ada yang berfaedah'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab5_40',
      'pulauId': 5,
      'tahap': 4,
      'pertanyaan': 'Zakat adalah salah satu rukun Islam yang ke?',
      'opsi': ['Ketiga', 'Keempat', 'Kelima', 'Keenam'],
      'jawabanBenar': 0
    },
    // Pulau 6 - Puasa (Bab 6: Puasa Ramadhan)
    {
      'id': 'bab6_01',
      'pulauId': 6,
      'tahap': 1,
      'pertanyaan': 'Sebab wajib puasa Ramadhan ada berapa?',
      'opsi': ['3', '4', '5', '6'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab6_02',
      'pulauId': 6,
      'tahap': 1,
      'pertanyaan': 'Sebab wajib puasa pertama adalah?',
      'opsi': ['Sya\'ban genap 30 hari', 'Melihat hilal', 'Kesaksian adil', 'Kabar riwayat adil'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab6_03',
      'pulauId': 6,
      'tahap': 1,
      'pertanyaan': 'Sebab wajib puasa kedua adalah?',
      'opsi': ['Rukyat hilal', 'Sya\'ban genap 30 hari', 'Kesaksian adil', 'Ijtihad'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab6_04',
      'pulauId': 6,
      'tahap': 1,
      'pertanyaan': 'Sebab wajib puasa ketiga adalah?',
      'opsi': ['Kesaksian adil', 'Sya\'ban genap 30 hari', 'Rukyat hilal', 'Ijtihad'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab6_05',
      'pulauId': 6,
      'tahap': 1,
      'pertanyaan': 'Sebab wajib puasa keempat adalah?',
      'opsi': ['Kabar riwayat adil', 'Sya\'ban genap 30 hari', 'Rukyat hilal', 'Kesaksian adil'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab6_06',
      'pulauId': 6,
      'tahap': 1,
      'pertanyaan': 'Sebab wajib puasa kelima adalah?',
      'opsi': ['Ijtihad', 'Sya\'ban genap 30 hari', 'Rukyat hilal', 'Kesaksian adil'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab6_07',
      'pulauId': 6,
      'tahap': 2,
      'pertanyaan': 'Syarat wajib puasa ada berapa?',
      'opsi': ['3', '4', '5', '6'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab6_08',
      'pulauId': 6,
      'tahap': 2,
      'pertanyaan': 'Syarat wajib puasa pertama adalah?',
      'opsi': ['Islam', 'Baligh', 'Berakal sehat', 'Mampu'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab6_09',
      'pulauId': 6,
      'tahap': 2,
      'pertanyaan': 'Syarat wajib puasa kedua adalah?',
      'opsi': ['Islam', 'Baligh', 'Berakal sehat', 'Mampu'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab6_10',
      'pulauId': 6,
      'tahap': 2,
      'pertanyaan': 'Syarat wajib puasa ketiga adalah?',
      'opsi': ['Islam', 'Baligh', 'Berakal sehat', 'Mampu'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab6_11',
      'pulauId': 6,
      'tahap': 2,
      'pertanyaan': 'Syarat wajib puasa keempat adalah?',
      'opsi': ['Islam', 'Baligh', 'Berakal sehat', 'Mampu'],
      'jawabanBenar': 3
    },
    {
      'id': 'bab6_12',
      'pulauId': 6,
      'tahap': 2,
      'pertanyaan': 'Syarat wajib puasa keenam adalah?',
      'opsi': ['Islam', 'Baligh', 'Berakal sehat', 'Mukim'],
      'jawabanBenar': 3
    },
    {
      'id': 'bab6_13',
      'pulauId': 6,
      'tahap': 3,
      'pertanyaan': 'Syarat sah puasa ada berapa?',
      'opsi': ['2', '3', '4', '5'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab6_14',
      'pulauId': 6,
      'tahap': 3,
      'pertanyaan': 'Syarat sah puasa pertama adalah?',
      'opsi': ['Islam', 'Tamyiz', 'Suci dari haid/nifas', 'Mengetahui waktu'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab6_15',
      'pulauId': 6,
      'tahap': 3,
      'pertanyaan': 'Syarat sah puasa kedua adalah?',
      'opsi': ['Islam', 'Tamyiz', 'Suci dari haid/nifas', 'Mengetahui waktu'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab6_16',
      'pulauId': 6,
      'tahap': 3,
      'pertanyaan': 'Syarat sah puasa ketiga adalah?',
      'opsi': ['Islam', 'Tamyiz', 'Suci dari haid/nifas', 'Mengetahui waktu'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab6_17',
      'pulauId': 6,
      'tahap': 3,
      'pertanyaan': 'Syarat sah puasa keempat adalah?',
      'opsi': ['Islam', 'Tamyiz', 'Suci dari haid/nifas', 'Mengetahui waktu yang diperbolehkan'],
      'jawabanBenar': 3
    },
    {
      'id': 'bab6_18',
      'pulauId': 6,
      'tahap': 3,
      'pertanyaan': 'Tamyiz artinya?',
      'opsi': ['Mampu membedakan baik dan buruk', 'Mampu membaca', 'Mampu menulis', 'Mampu berjalan'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab6_19',
      'pulauId': 6,
      'tahap': 3,
      'pertanyaan': 'Rukun puasa ada berapa?',
      'opsi': ['2', '3', '4', '5'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab6_20',
      'pulauId': 6,
      'tahap': 3,
      'pertanyaan': 'Rukun puasa pertama adalah?',
      'opsi': ['Niat di malam hari', 'Menahan diri', 'Orang berpuasa', 'Sahur'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab6_21',
      'pulauId': 6,
      'tahap': 3,
      'pertanyaan': 'Rukun puasa kedua adalah?',
      'opsi': ['Niat di malam hari', 'Menahan diri dari pembatal', 'Orang berpuasa', 'Sahur'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab6_22',
      'pulauId': 6,
      'tahap': 3,
      'pertanyaan': 'Rukun puasa ketiga adalah?',
      'opsi': ['Niat di malam hari', 'Menahan diri dari pembatal', 'Orang berpuasa', 'Sahur'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab6_23',
      'pulauId': 6,
      'tahap': 3,
      'pertanyaan': 'Niat puasa wajib Ramadhan dilakukan?',
      'opsi': ['Setiap malam hari sebelum Subuh', 'Hanya sekali', 'Setiap minggu', 'Setiap bulan'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab6_24',
      'pulauId': 6,
      'tahap': 3,
      'pertanyaan': 'Puasa dilakukan dari?',
      'opsi': ['Fajar hingga Maghrib', 'Subuh hingga Isya', 'Pagi hingga petang', 'Malam hingga pagi'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab6_25',
      'pulauId': 6,
      'tahap': 4,
      'pertanyaan': 'Pembatal puasa ada berapa?',
      'opsi': ['5', '6', '7', '8'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab6_26',
      'pulauId': 6,
      'tahap': 4,
      'pertanyaan': 'Pembatal puasa pertama adalah?',
      'opsi': ['Murtad', 'Haid', 'Nifas', 'Melahirkan'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab6_27',
      'pulauId': 6,
      'tahap': 4,
      'pertanyaan': 'Pembatal puasa kedua adalah?',
      'opsi': ['Murtad', 'Haid', 'Nifas', 'Melahirkan'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab6_28',
      'pulauId': 6,
      'tahap': 4,
      'pertanyaan': 'Pembatal puasa ketiga adalah?',
      'opsi': ['Murtad', 'Haid', 'Nifas', 'Melahirkan'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab6_29',
      'pulauId': 6,
      'tahap': 4,
      'pertanyaan': 'Pembatal puasa keempat adalah?',
      'opsi': ['Murtad', 'Haid', 'Nifas', 'Melahirkan'],
      'jawabanBenar': 3
    },
    {
      'id': 'bab6_30',
      'pulauId': 6,
      'tahap': 4,
      'pertanyaan': 'Pembatal puasa kelima adalah?',
      'opsi': ['Hilang akal/gila', 'Pingsan disengaja', 'Makan sengaja', 'Berhadats'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab6_31',
      'pulauId': 6,
      'tahap': 4,
      'pertanyaan': 'Pembatal puasa keenam adalah?',
      'opsi': ['Hilang akal/gila', 'Pingsan disengaja', 'Makan sengaja', 'Berhadats'],
      'jawabanBenar': 1
    },
    {
      'id': 'bab6_32',
      'pulauId': 6,
      'tahap': 4,
      'pertanyaan': 'Pembatal puasa keenam adalah?',
      'opsi': ['Hilang akal/gila', 'Pingsan disengaja', 'Makan sengaja', 'Berhadats'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab6_33',
      'pulauId': 6,
      'tahap': 4,
      'pertanyaan': 'Makan lupa dalam puasa?',
      'opsi': ['Puasa tetap sah', 'Puasa batal', 'Harus mengganti', 'Tidak boleh'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab6_34',
      'pulauId': 6,
      'tahap': 4,
      'pertanyaan': 'Hal yang tidak membatalkan puasa ada berapa?',
      'opsi': ['5', '6', '7', '8'],
      'jawabanBenar': 2
    },
    {
      'id': 'bab6_35',
      'pulauId': 6,
      'tahap': 4,
      'pertanyaan': 'Menelan ludah murni dalam mulut?',
      'opsi': ['Tidak membatalkan puasa', 'Membatalkan puasa', 'Harus mengganti', 'Tidak boleh'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab6_36',
      'pulauId': 6,
      'tahap': 4,
      'pertanyaan': 'Debu jalanan masuk tanpa sengaja?',
      'opsi': ['Tidak membatalkan puasa', 'Membatalkan puasa', 'Harus mengganti', 'Tidak boleh'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab6_37',
      'pulauId': 6,
      'tahap': 4,
      'pertanyaan': 'Lalat masuk ke mulut tanpa sengaja?',
      'opsi': ['Tidak membatalkan puasa', 'Membatalkan puasa', 'Harus mengganti', 'Tidak boleh'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab6_38',
      'pulauId': 6,
      'tahap': 1,
      'pertanyaan': 'Qadha puasa adalah?',
      'opsi': ['Mengganti puasa yang ditinggalkan', 'Membayar fidyah', 'Memberi kaffarat', 'Makan sahur'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab6_39',
      'pulauId': 6,
      'tahap': 2,
      'pertanyaan': 'Fidyah puasa adalah?',
      'opsi': ['Memberi makan fakir miskin', 'Mengganti puasa', 'Memberi kaffarat', 'Makan sahur'],
      'jawabanBenar': 0
    },
    {
      'id': 'bab6_40',
      'pulauId': 6,
      'tahap': 2,
      'pertanyaan': 'Kaffarat puasa adalah?',
      'opsi': ['Membayar denda berat karena melanggar puasa', 'Mengganti puasa', 'Memberi makan fakir', 'Makan sahur'],
      'jawabanBenar': 0
    },
  ];

  static List<Map<String, dynamic>> getSoalPulau(int pulauId) {
    if (!ProgressionFSM.activeIslandIds.contains(pulauId)) return [];
    if (pulauId == 6) {
      final sourceIslandIds = ProgressionFSM.activeIslandIds
          .where((islandId) => islandId != 6)
          .toSet();
      final combined = bank
          .where((question) => sourceIslandIds.contains(question['pulauId']))
          .toList();
      return FisherYatesShuffler.acakDaftarSoal(combined).take(8).toList();
    }
    final filtered =
        bank.where((question) => question['pulauId'] == pulauId).toList();
    return FisherYatesShuffler.acakDaftarSoal(filtered).take(6).toList();
  }

  static List<Map<String, dynamic>> getSoalPetualangan(int pulauId) {
    if (!ProgressionFSM.activeIslandIds.contains(pulauId)) return [];
    final filtered =
        bank.where((question) => question['pulauId'] == pulauId).toList();
    return FisherYatesShuffler.acakDaftarSoal(filtered).take(20).toList();
  }

  static Map<String, dynamic> getAdaptiveAdventureSession(
      int pulauId, List<String> wrongQuestionIds) {
    if (!ProgressionFSM.activeIslandIds.contains(pulauId)) return {};
    final filtered =
        bank.where((question) => question['pulauId'] == pulauId).toList();
    return FisherYatesShuffler.generateAdaptiveSession(
      pulauId,
      filtered,
      wrongQuestionIds: wrongQuestionIds,
    );
  }

  static List<Map<String, dynamic>> getSoalTahap(int pulauId, int tahap) {
    if (!ProgressionFSM.activeIslandIds.contains(pulauId) ||
        tahap < 1 ||
        tahap > 4) {
      return [];
    }
    if (pulauId == 6) {
      return getSoalPulau(6);
    }
    final filtered = bank
        .where((question) =>
            question['pulauId'] == pulauId && question['tahap'] == tahap)
        .toList();
    return FisherYatesShuffler.acakDaftarSoal(filtered);
  }
}
