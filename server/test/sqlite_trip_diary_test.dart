import 'dart:io';

import 'package:driver_shifts_server/driver_shifts_server.dart';
import 'package:driver_shifts_server/src/data/sqlite_trip_diary.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  late Directory dir;
  late String path;
  late TripsFile first, second;
  setUp(() {
    dir = Directory.systemTemp.createTempSync();
    path = '${dir.path}/auth.sqlite';
    final db = sqlite3.open(path);
    db.execute("""
    CREATE TABLE users(id TEXT PRIMARY KEY,login TEXT UNIQUE,salt TEXT,hash TEXT);
    INSERT INTO users VALUES ('a','alice','salt','hash'),('b','bob','salt','hash');
  """);
    db.dispose();
    first = TripsFile(File('${dir.path}/a.json'));
    second = TripsFile(File('${dir.path}/b.json'));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Database open() {
    final db = AuthApi(dir).db;
    addTearDown(db.dispose);
    return db;
  }

  test(
    'imports both drivers once, ignores unowned data and leaves files intact',
    () {
      first.save([trip()]);
      second.save([trip(amount: 500)]);
      TripsFile(File('${dir.path}/trips.json')).save([trip(id: 'legacy')]);
      final db = open();
      expect(db.userVersion, 1);
      expect(db.select('SELECT * FROM trips'), hasLength(2));
      expect(SqliteTripDiary(db, 'a').tripsOn(trip().date), [trip()]);
      expect(SqliteTripDiary(db, 'b').tripsOn(trip().date), [
        trip(amount: 500),
      ]);
      final before = first.file.readAsStringSync();
      final extra = trip(
        id: 'extra',
        start: '2026-10-01T08:32:00+05:00',
        end: '2026-10-01T08:45:00+05:00',
      );
      expect(SqliteTripDiary(db, 'a').add(extra), isA<TripCreated>());
      expect(first.file.readAsStringSync(), before);
      first.file.writeAsStringSync('invalid');
      expect(SqliteTripDiary(open(), 'a').tripsOn(trip().date), [
        trip(),
        extra,
      ]);
    },
  );

  test('invalid file rolls back schema and data, retry succeeds', () {
    first.save([trip()]);
    second.file.writeAsStringSync('[{}]');
    expect(() => AuthApi(dir), throwsFormatException);
    final db = sqlite3.open(path);
    expect(db.userVersion, 0);
    expect(
      db.select("SELECT name FROM sqlite_master WHERE name='trips'"),
      isEmpty,
    );
    db.dispose();
    second.save([trip()]);
    expect(open().select('SELECT * FROM trips'), hasLength(2));
  });

  test('two connections enforce idempotency, UTC overlap and local dates', () {
    final a = SqliteTripDiary(open(), 'a');
    final b = SqliteTripDiary(open(), 'a');
    final night = trip(
      start: '2026-10-02T00:05:00+05:00',
      end: '2026-10-01T20:00:00Z',
    );
    expect(a.add(night), isA<TripCreated>());
    expect(b.add(night), isA<TripAlreadyExists>());
    expect(b.add(trip()), isA<TripIdConflict>());
    expect(
      b.add(
        trip(
          id: 'other',
          start: '2026-10-01T19:45:00Z',
          end: '2026-10-01T20:30:00Z',
        ),
      ),
      isA<TripOverlap>(),
    );
    expect(b.days(), ['2026-10-02']);
    expect(b.tripsOn('2026-10-02'), [night]);
  });

  test('foreign keys reject unknown drivers and release write lock', () {
    final db = open();
    expect(
      () => SqliteTripDiary(db, 'unknown').add(trip()),
      throwsA(isA<SqliteException>()),
    );
    expect(SqliteTripDiary(db, 'a').add(trip()), isA<TripCreated>());
    expect(second.file.existsSync(), isFalse);
    expect(first.file.existsSync(), isFalse);
  });
}
