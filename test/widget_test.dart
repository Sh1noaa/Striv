import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:strive/data/strive_datasets.dart';
import 'package:strive/main.dart';
import 'package:strive/modals/pauli_drill_modal.dart';
import 'package:strive/modals/prodi_recommender_modal.dart';
import 'package:strive/modals/share_card_modal.dart';
import 'package:strive/modals/target_picker_sheets.dart';
import 'package:strive/models/strive_models.dart';
import 'package:strive/screens/onboarding_screen.dart';
import 'package:strive/services/analytics_engine.dart';
import 'package:strive/services/samapta_engine.dart';
import 'package:strive/services/strive_store.dart';
import 'package:strive/theme/strive_theme.dart';
import 'package:strive/widgets/curved_bottom_nav.dart';

void main() {
  testWidgets(
    'Strive full-animated Sky-Blue app boots to AuthScreen, loads Demo 4 Bulan, and opens Focus Session',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const StriveApp());
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Striv'), findsWidgets);
      expect(find.text('Masuk'), findsOneWidget);
      expect(find.text('Daftar'), findsOneWidget);

      // Switch to Daftar tab and verify smooth register heading
      await tester.tap(find.text('Daftar'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Buat akun baru'), findsOneWidget);

      // Load Demo 4 Bulan directly from AuthScreen
      final demoBtn = find.text('Coba Akun Demo 4 Bulan');
      await tester.ensureVisible(demoBtn);
      await tester.tap(demoBtn);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.pump(const Duration(milliseconds: 1400));
      await tester.pump(const Duration(milliseconds: 400));

      // Verify Companion Home CTA & all 5 smooth animated bottom nav items
      expect(find.text('Mulai sesi fokus'), findsOneWidget);
      final navFinder = find.byType(CurvedBottomNav);
      for (final label in ['Jalur', 'Grafik', 'Catat', 'Materi', 'Profil']) {
        expect(
          find.descendant(of: navFinder, matching: find.text(label)),
          findsOneWidget,
        );
      }

      final expectedIndices = {
        'Grafik': 1,
        'Catat': 2,
        'Materi': 3,
        'Profil': 4,
        'Jalur': 0,
      };
      for (final entry in expectedIndices.entries) {
        await tester.tap(
          find.descendant(of: navFinder, matching: find.text(entry.key)),
        );
        await tester.pump(const Duration(milliseconds: 350));
        final stack = tester.widget<IndexedStack>(find.byType(IndexedStack));
        expect(stack.index, equals(entry.value));
      }

      // Open Focus Session modal and verify peeking mascot & chips render cleanly
      await tester.tap(find.text('Mulai sesi fokus'));
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Sesi Fokus'), findsOneWidget);
      expect(find.text('Mau fokus apa?'), findsOneWidget);
    },
  );

  testWidgets(
    'Animated Onboarding 3 intro slides and personalization flow render without overflow',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final store = StriveStore();
      await store.init();
      store.registerGmail(
        name: 'Raka',
        email: 'raka@gmail.com',
        password: 'password123',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: StriveTheme.build(store.palette),
          home: OnboardingScreen(store: store),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      // Slide 0 -> Slide 1 -> Slide 2 -> Stage 3 (Personalization)
      expect(find.text('Kenalan dengan teman fokusmu'), findsOneWidget);
      await tester.tap(find.text('Lanjut'));
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Lacak waktu & progresmu'), findsOneWidget);

      await tester.tap(find.text('Lanjut'));
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Rayakan tiap langkah kecil'), findsOneWidget);

      await tester.tap(find.text('Lewati'));
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Halo, Pejuang 2027'), findsOneWidget);
    },
  );

  test(
    'Samapta engine computes scores and AI Coach prescriptions accurately',
    () {
      const rec = SamaptaRecord(
        id: 'test-1',
        date: '2026-11-26',
        gender: 'pria',
        lari: 2550,
        pullup: 9,
        situp: 31,
        pushup: 33,
        shuttle: 18.2,
        renang: 34,
        renangStatus: 'lulus',
      );
      final diag = SamaptaEngine.prescribe(rec);
      expect(diag.result.finalScore, isNotNull);
      expect(diag.result.pass, isTrue);
      expect(diag.cards.length, equals(6));
      expect(diag.plan.length, equals(7));
    },
  );

  test(
    'StriveStore handles Gmail register, demo load, and 3-mode logout',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = StriveStore();
      await store.init();

      final err = store.registerGmail(
        name: 'Raka',
        email: 'raka@gmail.com',
        password: 'password123',
      );
      expect(err, isNull);
      expect(store.activeAccount, isNotNull);

      store.loadDemo();
      expect(store.profile, isNotNull);
      expect(store.logs.length, greaterThan(50));
      expect(store.tryouts.length, greaterThanOrEqualTo(15));

      store.logout(mode: 'account');
      expect(store.activeAccount, isNull);
    },
  );

  testWidgets(
    '100x PTN, Prodi & Kedinasan datasets load cleanly and pickers search without overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final universities = await StriveDatasets.loadUniversities();
      final totalPtnMajors = universities.fold<int>(
        0,
        (acc, u) => acc + u.majors.length,
      );
      expect(universities.length, greaterThanOrEqualTo(170));
      expect(totalPtnMajors, greaterThanOrEqualTo(8000));

      final kedinasan = await StriveDatasets.loadKedinasan();
      final totalKedMajors = kedinasan.fold<int>(
        0,
        (acc, k) => acc + k.majors.length,
      );
      expect(kedinasan.length, greaterThanOrEqualTo(115));
      expect(totalKedMajors, greaterThanOrEqualTo(600));

      final palette = StriveColors.paletteOf('sky');
      PtnTarget? pickedPtn;
      KedinasanTarget? pickedKed;

      await tester.pumpWidget(
        MaterialApp(
          theme: StriveTheme.build(palette),
          home: Scaffold(
            body: Builder(
              builder: (ctx) => Column(
                children: [
                  ElevatedButton(
                    onPressed: () async {
                      pickedPtn = await showPtnPickerSheet(ctx, palette, null);
                    },
                    child: const Text('OPEN_PTN'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      pickedKed = await showKedinasanPickerSheet(
                        ctx,
                        palette,
                        null,
                      );
                    },
                    child: const Text('OPEN_KED'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // Test PTN picker multi-token search & selection
      await tester.tap(find.text('OPEN_PTN'));
      await tester.pumpAndSettle();
      expect(find.textContaining('177 kampus'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'itb informatika');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Teknik Informatika (STEI-K)'));
      await tester.pumpAndSettle();
      expect(pickedPtn?.univId, equals('itb'));

      // Test Kedinasan picker search & prodi selection
      await tester.tap(find.text('OPEN_KED'));
      await tester.pumpAndSettle();
      expect(find.textContaining('119 instansi'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'stan akuntansi');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Akuntansi Sektor Publik'));
      await tester.pumpAndSettle();
      expect(pickedKed?.id, equals('stan-asp'));
    },
  );

  testWidgets(
    'Security hashing, persisted syllabus hits, recommender, 3-mode drills, and Wrapped card work cleanly',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // 1. Verify salted SHA-256 local password hashing + persistence across reload
      final store = StriveStore();
      await store.init();
      expect(
        store.registerGmail(
          name: 'Sari',
          email: 'sari@gmail.com',
          password: 'secret123',
        ),
        isNull,
      );
      expect(store.activeAccount!.password.startsWith('sha256:v1:'), isTrue);
      expect(store.activeAccount!.password, isNot(equals('secret123')));

      store.loadDemo();
      store.cycleSyllabus('utbk-pu-penalaran-induktif');
      final savedHits = store.todaySyllabusHits;
      expect(savedHits, greaterThanOrEqualTo(1));

      final reloaded = StriveStore();
      await reloaded.init();
      expect(reloaded.todaySyllabusHits, equals(savedHits));

      // Pre-cache assets in real async zone
      await tester.runAsync(() async {
        await StriveDatasets.loadUniversities();
        await StriveDatasets.loadKedinasan();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: StriveTheme.build(store.palette),
          home: Scaffold(
            body: Builder(
              builder: (ctx) => Column(
                children: [
                  ElevatedButton(
                    onPressed: () => showProdiRecommenderModal(ctx, store),
                    child: const Text('OPEN_RECO'),
                  ),
                  ElevatedButton(
                    onPressed: () => showPauliDrillModal(ctx, store),
                    child: const Text('OPEN_DRILL'),
                  ),
                  ElevatedButton(
                    onPressed: () => showShareCardModal(ctx, store),
                    child: const Text('OPEN_SHARE'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // 2. Smart 9.179-Prodi Recommender
      await tester.tap(find.text('OPEN_RECO'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Rekomendasi Prodi Otomatis'), findsOneWidget);
      expect(find.text('Sudah Aman'), findsOneWidget);
      expect(find.text('Hampir Tembus'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded).first);
      await tester.pump(const Duration(milliseconds: 350));

      // 3. 3-Mode Micro-Drill Hub (Pauli -> Kecermatan -> Hitung Cepat)
      await tester.tap(find.text('OPEN_DRILL'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Micro-Drill 60 Detik'), findsOneWidget);
      await tester.tap(find.text('Kecermatan'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Hitung Cepat'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byIcon(Icons.chevron_left_rounded).first);
      await tester.pump(const Duration(milliseconds: 350));

      // 4. Share Card Modal -> Rapor Wrapped switcher
      await tester.tap(find.text('OPEN_SHARE'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.tap(find.text('Rapor Wrapped'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Bagikan Rapor Wrapped PNG'), findsOneWidget);
    },
  );

  test(
    'TKA subtests use 200-800 scale and UTBK subtests use max 1000 per subtest',
    () {
      expect(StriveDatasets.utbkSubtests.length, equals(7));
      for (final s in StriveDatasets.utbkSubtests) {
        expect(s.max, equals(1000));
      }

      const customProfile = UserProfile(
        name: 'Tester',
        school: 'SMA 1',
        gender: 'pria',
        tracks: ['utbk', 'tka'],
        tkaType: 'campuran',
        tkaCustom: ['Bahasa Arab'],
        tkaTarget: 950,
        ptn1: PtnTarget(
          univId: 'ui',
          univName: 'UI',
          majorId: 'ui-ik',
          majorName: 'Ilmu Komputer',
          targetScore: 760,
        ),
        timeCapsule: TimeCapsule(
          message: 'Semangat',
          writtenAt: '2026-12-02',
          unlockDate: '2027-04-21',
        ),
        createdAt: '2026-12-02',
      );
      final tkaSubs = StriveDatasets.tkaSubtestsFor(customProfile);
      expect(tkaSubs.length, equals(9));
      for (final s in tkaSubs) {
        expect(s.min, equals(200));
        expect(s.max, equals(800));
      }

      final targets = AnalyticsEngine.targets(customProfile);
      expect(targets['utbk'], equals(760));
      expect(targets['tka'], equals(800));
    },
  );
}
