import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/app_notification.dart';
import '../models/blood_request.dart';
import '../models/donation_record.dart';
import '../models/donor.dart';
import '../models/hospital.dart';
import '../services/blood_matching_service.dart';

class DatabaseHelper {
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'munqith_damascus.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE hospitals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        neighborhood TEXT NOT NULL,
        phone TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE donors (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        full_name TEXT NOT NULL,
        blood_type TEXT NOT NULL,
        gender TEXT NOT NULL,
        phone TEXT NOT NULL,
        neighborhood TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        last_donation_date TEXT,
        is_available INTEGER NOT NULL DEFAULT 1,
        total_donations INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE blood_requests (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_name TEXT NOT NULL,
        blood_type TEXT NOT NULL,
        units_needed INTEGER NOT NULL DEFAULT 1,
        urgency TEXT NOT NULL,
        hospital_id INTEGER NOT NULL,
        contact_phone TEXT NOT NULL,
        notes TEXT,
        status TEXT NOT NULL DEFAULT 'open',
        created_at TEXT NOT NULL,
        FOREIGN KEY (hospital_id) REFERENCES hospitals(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE notifications (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        donor_id INTEGER NOT NULL,
        request_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        distance_km REAL NOT NULL,
        is_read INTEGER NOT NULL DEFAULT 0,
        response_status TEXT NOT NULL DEFAULT 'pending',
        created_at TEXT NOT NULL,
        FOREIGN KEY (donor_id) REFERENCES donors(id) ON DELETE CASCADE,
        FOREIGN KEY (request_id) REFERENCES blood_requests(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE donations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        donor_id INTEGER NOT NULL,
        hospital_id INTEGER NOT NULL,
        request_id INTEGER,
        donation_date TEXT NOT NULL,
        notes TEXT,
        FOREIGN KEY (donor_id) REFERENCES donors(id) ON DELETE CASCADE,
        FOREIGN KEY (hospital_id) REFERENCES hospitals(id) ON DELETE CASCADE,
        FOREIGN KEY (request_id) REFERENCES blood_requests(id) ON DELETE SET NULL
      )
    ''');

    await _seedDamascusData(db);
  }

  /// بيانات تجريبية واقعية لمدينة دمشق (مشافي، متبرعون، طلبات طارئة، إشعارات)
  Future<void> _seedDamascusData(Database db) async {
    final now = DateTime.now();

    final hospitals = [
      const Hospital(
        name: 'مشفى المواساة الجامعي',
        neighborhood: 'المزة - أوتوستراد المزة',
        phone: '011-2126500',
        latitude: 33.5138,
        longitude: 36.2633,
      ),
      const Hospital(
        name: 'المستشفى الوطني الجامعي',
        neighborhood: 'المزة - ساحة الأمويين',
        phone: '011-2126100',
        latitude: 33.5112,
        longitude: 36.2665,
      ),
      const Hospital(
        name: 'مشفى دمشق (المجتهد)',
        neighborhood: 'المجتهد - الميدان',
        phone: '011-2216000',
        latitude: 33.5015,
        longitude: 36.2921,
      ),
      const Hospital(
        name: 'مشفى الأطفال الجامعي',
        neighborhood: 'المزة',
        phone: '011-2126800',
        latitude: 33.5145,
        longitude: 36.2618,
      ),
      const Hospital(
        name: 'مشفى ابن النفيس',
        neighborhood: 'ركن الدين',
        phone: '011-5112400',
        latitude: 33.5364,
        longitude: 36.2952,
      ),
      const Hospital(
        name: 'مشفى الشامي',
        neighborhood: 'المهاجرين',
        phone: '011-3719100',
        latitude: 33.5248,
        longitude: 36.2775,
      ),
      const Hospital(
        name: 'مشفى دمشق العسكري',
        neighborhood: 'برزة',
        phone: '011-5161000',
        latitude: 33.5562,
        longitude: 36.3145,
      ),
      const Hospital(
        name: 'بنك الدم المركزي',
        neighborhood: 'المزة - فيلات غربية',
        phone: '011-6114200',
        latitude: 33.5055,
        longitude: 36.2508,
      ),
    ];

    for (final h in hospitals) {
      await db.insert('hospitals', h.toMap()..remove('id'));
    }

    final donors = [
      Donor(
        fullName: 'أحمد العلي',
        bloodType: 'O-',
        gender: 'male',
        phone: '0933-112233',
        neighborhood: 'المزة - شيخ سعد',
        latitude: 33.5082,
        longitude: 36.2580,
        lastDonationDate: now.subtract(const Duration(days: 120)),
        totalDonations: 4,
      ),
      Donor(
        fullName: 'سارة الخوري',
        bloodType: 'A+',
        gender: 'female',
        phone: '0944-556677',
        neighborhood: 'أبو رمانة',
        latitude: 33.5198,
        longitude: 36.2835,
        lastDonationDate: now.subtract(const Duration(days: 150)),
        totalDonations: 2,
      ),
      Donor(
        fullName: 'محمد الحسن',
        bloodType: 'O+',
        gender: 'male',
        phone: '0955-889900',
        neighborhood: 'الميدان',
        latitude: 33.4975,
        longitude: 36.2980,
        lastDonationDate: now.subtract(const Duration(days: 35)), // في فترة الانتظار
        totalDonations: 6,
      ),
      Donor(
        fullName: 'لينا الشهابي',
        bloodType: 'B-',
        gender: 'female',
        phone: '0966-223344',
        neighborhood: 'المالكي',
        latitude: 33.5210,
        longitude: 36.2750,
        lastDonationDate: null, // لم تتبرع من قبل - مؤهلة
        totalDonations: 0,
      ),
      Donor(
        fullName: 'طارق المنصور',
        bloodType: 'AB+',
        gender: 'male',
        phone: '0932-445566',
        neighborhood: 'كفرسوسة',
        latitude: 33.4990,
        longitude: 36.2695,
        lastDonationDate: now.subtract(const Duration(days: 95)),
        totalDonations: 3,
      ),
      Donor(
        fullName: 'نور الهدى كنعان',
        bloodType: 'A-',
        gender: 'female',
        phone: '0991-778899',
        neighborhood: 'المهاجرين',
        latitude: 33.5270,
        longitude: 36.2790,
        lastDonationDate: now.subtract(const Duration(days: 60)), // في فترة الانتظار (أنثى 120)
        totalDonations: 1,
      ),
      Donor(
        fullName: 'كريم الدباس',
        bloodType: 'O-',
        gender: 'male',
        phone: '0938-661122',
        neighborhood: 'البرامكة',
        latitude: 33.5105,
        longitude: 36.2865,
        lastDonationDate: now.subtract(const Duration(days: 110)),
        totalDonations: 5,
      ),
      Donor(
        fullName: 'رامي عيسى',
        bloodType: 'B+',
        gender: 'male',
        phone: '0945-334455',
        neighborhood: 'ركن الدين',
        latitude: 33.5380,
        longitude: 36.2980,
        lastDonationDate: now.subtract(const Duration(days: 130)),
        totalDonations: 3,
      ),
      Donor(
        fullName: 'رنا سليمان',
        bloodType: 'O+',
        gender: 'female',
        phone: '0951-990011',
        neighborhood: 'مشروع دمر',
        latitude: 33.5345,
        longitude: 36.2240,
        lastDonationDate: now.subtract(const Duration(days: 140)),
        totalDonations: 2,
      ),
      Donor(
        fullName: 'باسل خليل',
        bloodType: 'A+',
        gender: 'male',
        phone: '0934-770088',
        neighborhood: 'جرمانا',
        latitude: 33.4865,
        longitude: 36.3480,
        lastDonationDate: now.subtract(const Duration(days: 105)),
        totalDonations: 4,
      ),
    ];

    for (final d in donors) {
      await db.insert('donors', d.toMap()..remove('id'));
    }

    // طلبات دم أولية في مشافي دمشق
    final req1Id = await db.insert('blood_requests', {
      'patient_name': 'خالد عبد الرحمن',
      'blood_type': 'O-',
      'units_needed': 2,
      'urgency': 'critical',
      'hospital_id': 1, // مشفى المواساة الجامعي
      'contact_phone': '0933-900100',
      'notes': 'حالة إسعافية - قسم الجراحة العامة، مطلوب وحدتان بشكل فوري',
      'status': 'open',
      'created_at': now.subtract(const Duration(minutes: 25)).toIso8601String(),
    });

    final req2Id = await db.insert('blood_requests', {
      'patient_name': 'طفل - قسم الحواضن',
      'blood_type': 'A+',
      'units_needed': 1,
      'urgency': 'urgent',
      'hospital_id': 4, // مشفى الأطفال الجامعي
      'contact_phone': '0944-800200',
      'notes': 'حاجة عاجلة لوحدة دم طازج في مشفى الأطفال بالمزة',
      'status': 'open',
      'created_at': now.subtract(const Duration(hours: 2)).toIso8601String(),
    });

    await db.insert('blood_requests', {
      'patient_name': 'سمر محمود',
      'blood_type': 'B+',
      'units_needed': 2,
      'urgency': 'normal',
      'hospital_id': 5, // مشفى ابن النفيس
      'contact_phone': '0955-700300',
      'notes': 'عمل جراحي مبرمج صباح الغد في مشفى ابن النفيس',
      'status': 'open',
      'created_at': now.subtract(const Duration(hours: 5)).toIso8601String(),
    });

    // إشعارات أولية مرتبطة بالحالات الحرجة
    await db.insert('notifications', {
      'donor_id': 1, // أحمد العلي (O-)
      'request_id': req1Id,
      'title': 'نداء استغاثة حرج - زمرة O-',
      'body':
          'مشفى المواساة الجامعي بحاجة فورية لوحدتين من زمرة O- (المسافة 0.79 كم). أنت مؤهل للتبرع الآن.',
      'distance_km': 0.79,
      'is_read': 0,
      'response_status': 'pending',
      'created_at': now.subtract(const Duration(minutes: 24)).toIso8601String(),
    });

    await db.insert('notifications', {
      'donor_id': 7, // كريم الدباس (O-)
      'request_id': req1Id,
      'title': 'نداء استغاثة حرج - زمرة O-',
      'body':
          'مشفى المواساة الجامعي بحاجة فورية لوحدتين من زمرة O- (المسافة 2.18 كم). أنت مؤهل للتبرع الآن.',
      'distance_km': 2.18,
      'is_read': 0,
      'response_status': 'pending',
      'created_at': now.subtract(const Duration(minutes: 24)).toIso8601String(),
    });

    await db.insert('notifications', {
      'donor_id': 2, // سارة الخوري (A+)
      'request_id': req2Id,
      'title': 'طلب تبرع عاجل - زمرة A+',
      'body':
          'مشفى الأطفال الجامعي بحاجة لوحدة من زمرة A+ (المسافة 2.10 كم).',
      'distance_km': 2.10,
      'is_read': 0,
      'response_status': 'pending',
      'created_at': now.subtract(const Duration(hours: 2)).toIso8601String(),
    });
  }

  // ===================== HOSPITALS =====================
  Future<List<Hospital>> getHospitals() async {
    final db = await database;
    final maps = await db.query('hospitals', orderBy: 'id ASC');
    return maps.map(Hospital.fromMap).toList();
  }

  Future<Hospital?> getHospitalById(int id) async {
    final db = await database;
    final maps = await db.query('hospitals', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Hospital.fromMap(maps.first);
  }

  // ===================== DONORS =====================
  Future<List<Donor>> getDonors() async {
    final db = await database;
    final maps = await db.query('donors', orderBy: 'id DESC');
    return maps.map(Donor.fromMap).toList();
  }

  Future<int> insertDonor(Donor donor) async {
    final db = await database;
    return db.insert('donors', donor.toMap()..remove('id'));
  }

  Future<void> toggleDonorAvailability(int donorId, bool isAvailable) async {
    final db = await database;
    await db.update(
      'donors',
      {'is_available': isAvailable ? 1 : 0},
      where: 'id = ?',
      whereArgs: [donorId],
    );
  }

  /// توثيق تبرع جديد وتحديث تاريخ آخر تبرع لحساب فترة الانتظار تلقائياً
  Future<void> recordDonation({
    required int donorId,
    required int hospitalId,
    int? requestId,
    String notes = '',
  }) async {
    final db = await database;
    final now = DateTime.now();

    await db.transaction((txn) async {
      final record = DonationRecord(
        donorId: donorId,
        hospitalId: hospitalId,
        requestId: requestId,
        donationDate: now,
        notes: notes,
      );
      await txn.insert('donations', record.toMap()..remove('id'));

      await txn.rawUpdate(
        '''
        UPDATE donors
        SET last_donation_date = ?, total_donations = total_donations + 1
        WHERE id = ?
        ''',
        [now.toIso8601String(), donorId],
      );
    });
  }

  // ===================== BLOOD REQUESTS =====================
  Future<List<BloodRequest>> getBloodRequests({bool onlyOpen = false}) async {
    final db = await database;
    final whereClause = onlyOpen ? "WHERE br.status = 'open'" : '';
    final maps = await db.rawQuery('''
      SELECT br.*,
             h.name AS hospital_name,
             h.neighborhood AS hospital_neighborhood,
             h.latitude AS hospital_lat,
             h.longitude AS hospital_lng
      FROM blood_requests br
      INNER JOIN hospitals h ON br.hospital_id = h.id
      $whereClause
      ORDER BY
        CASE br.status WHEN 'open' THEN 0 ELSE 1 END,
        CASE br.urgency WHEN 'critical' THEN 0 WHEN 'urgent' THEN 1 ELSE 2 END,
        br.created_at DESC
    ''');
    return maps.map(BloodRequest.fromMap).toList();
  }

  /// إنشاء طلب تبرع جديد وإرسال إشعارات فورية للمتبرعين المطابقين والمؤهلين
  Future<List<MatchedDonor>> createBloodRequestAndNotify({
    required BloodRequest request,
    double radiusKm = 15.0,
    DonationProtocol protocol = DonationProtocol.localProtocol,
  }) async {
    final db = await database;
    final requestId = await db.insert(
      'blood_requests',
      request.toMap()..remove('id'),
    );

    final hospital = await getHospitalById(request.hospitalId);
    if (hospital == null) return [];

    final allDonors = await getDonors();
    final matched = BloodMatchingService.findMatchingDonors(
      allDonors: allDonors,
      hospital: hospital,
      recipientBloodType: request.bloodType,
      maxRadiusKm: radiusKm,
      onlyEligible: true,
      protocol: protocol,
    );

    final urgencyText = BloodMatchingService.urgencyLabel(request.urgency);
    final now = DateTime.now();

    for (final m in matched) {
      if (m.donor.id == null) continue;
      final notif = AppNotification(
        donorId: m.donor.id!,
        requestId: requestId,
        title: '$urgencyText - مطلوب زمرة ${request.bloodType}',
        body:
            '${hospital.name} (${hospital.neighborhood}) بحاجة إلى ${request.unitsNeeded} وحدة دم للمريض ${request.patientName}. المسافة التقريبية: ${m.distanceKm} كم.',
        distanceKm: m.distanceKm,
        createdAt: now,
      );
      await db.insert('notifications', notif.toMap()..remove('id'));
    }

    return matched;
  }

  Future<void> updateRequestStatus(int requestId, String status) async {
    final db = await database;
    await db.update(
      'blood_requests',
      {'status': status},
      where: 'id = ?',
      whereArgs: [requestId],
    );
  }

  // ===================== NOTIFICATIONS =====================
  Future<List<AppNotification>> getNotifications() async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT n.*,
             d.full_name AS donor_name,
             d.blood_type AS donor_blood_type
      FROM notifications n
      INNER JOIN donors d ON n.donor_id = d.id
      ORDER BY n.created_at DESC
    ''');
    return maps.map(AppNotification.fromMap).toList();
  }

  Future<int> getUnreadNotificationCount() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM notifications WHERE is_read = 0',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> markAllNotificationsRead() async {
    final db = await database;
    await db.update('notifications', {'is_read': 1});
  }

  Future<void> respondToNotification({
    required int notificationId,
    required String status,
  }) async {
    final db = await database;
    await db.update(
      'notifications',
      {'response_status': status, 'is_read': 1},
      where: 'id = ?',
      whereArgs: [notificationId],
    );
  }

  // ===================== STATS =====================
  Future<Map<String, int>> getDashboardStats() async {
    final donors = await getDonors();
    final requests = await getBloodRequests(onlyOpen: true);
    final hospitals = await getHospitals();
    final db = await database;
    final donationsRes =
        await db.rawQuery('SELECT SUM(total_donations) AS total FROM donors');
    final totalDonations = Sqflite.firstIntValue(donationsRes) ?? 0;

    final eligibleCount = donors.where((d) {
      if (!d.isAvailable) return false;
      return BloodMatchingService.calculateEligibility(
        lastDonationDate: d.lastDonationDate,
        gender: d.gender,
      ).isEligible;
    }).length;

    final criticalCount =
        requests.where((r) => r.urgency == 'critical').length;

    return {
      'openRequests': requests.length,
      'criticalRequests': criticalCount,
      'eligibleDonors': eligibleCount,
      'totalDonors': donors.length,
      'hospitals': hospitals.length,
      'totalDonations': totalDonations,
    };
  }
}
