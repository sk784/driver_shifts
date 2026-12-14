import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import '../domain/offset_date_time.dart';
import '../domain/trip.dart';
import '../domain/trip_store.dart';
import 'trips_file.dart';

// Acquire the write lock before checking IDs and time intervals.
T _transaction<T>(Database db, T Function() run) {
  db.execute('BEGIN IMMEDIATE');
  try {
    final result = run();
    db.execute('COMMIT');
    return result;
  } catch (_) {
    db.execute('ROLLBACK');
    rethrow;
  }
}

void migrateTrips(Database db, Directory directory) {
  _transaction(db, () {
    if (db.userVersion >= 1) return;
    db.execute('''
      CREATE TABLE trips (
        user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        id TEXT NOT NULL,
        local_date TEXT NOT NULL,
        start_ms INTEGER NOT NULL,
        end_ms INTEGER NOT NULL CHECK (end_ms > start_ms),
        start_offset_min INTEGER NOT NULL,
        end_offset_min INTEGER NOT NULL,
        amount INTEGER NOT NULL CHECK (amount > 0),
        commission INTEGER NOT NULL CHECK (commission BETWEEN 0 AND amount),
        payment TEXT NOT NULL CHECK (payment IN ('cash','card')),
        PRIMARY KEY (user_id, id)
      );
      CREATE INDEX trips_day ON trips(user_id, local_date, start_ms);
      CREATE INDEX trips_interval ON trips(user_id, start_ms, end_ms);
    ''');
    for (final row in db.select('SELECT id FROM users')) {
      final owner = row['id'] as String;
      final file = File('${directory.path}/$owner.json');
      if (!file.existsSync()) continue;
      // The legacy loader validates all records, including overlaps and IDs.
      final store = TripStore();
      TripsFile(file).loadInto(store);
      final diary = SqliteTripDiary(db, owner);
      for (final trip in store.all()) {
        diary._insert(trip);
      }
    }
    db.userVersion = 1;
  });
}

class SqliteTripDiary implements TripDiary {
  SqliteTripDiary(this._db, this._owner);
  final Database _db;
  final String _owner;

  @override
  List<String> days() => _db
      .select(
        'SELECT DISTINCT local_date FROM trips WHERE user_id=? ORDER BY local_date',
        [_owner],
      )
      .map((row) => row['local_date'] as String)
      .toList();

  @override
  List<Trip> tripsOn(String date) => _db
      .select(
        'SELECT * FROM trips WHERE user_id=? AND local_date=? ORDER BY start_ms',
        [_owner, date],
      )
      .map(_read)
      .toList();

  @override
  AddTripResult add(Trip trip) => _transaction(_db, () {
    final existing = _db.select(
      'SELECT * FROM trips WHERE user_id=? AND id=?',
      [_owner, trip.id],
    ).firstOrNull;
    if (existing != null) {
      final other = _read(existing);
      return other == trip ? TripAlreadyExists(other) : TripIdConflict(other);
    }
    final overlap = _db.select(
      'SELECT * FROM trips WHERE user_id=? AND start_ms < ? AND end_ms > ? LIMIT 1',
      [
        _owner,
        trip.end.instant.millisecondsSinceEpoch,
        trip.start.instant.millisecondsSinceEpoch,
      ],
    ).firstOrNull;
    if (overlap != null) return TripOverlap(_read(overlap));
    _insert(trip);
    return TripCreated(trip);
  });

  void _insert(Trip trip) {
    _db.execute(
      '''INSERT INTO trips
      (user_id,id,local_date,start_ms,end_ms,start_offset_min,end_offset_min,amount,commission,payment)
      VALUES (?,?,?,?,?,?,?,?,?,?)''',
      [
        _owner,
        trip.id,
        trip.date,
        trip.start.instant.millisecondsSinceEpoch,
        trip.end.instant.millisecondsSinceEpoch,
        trip.start.offset.inMinutes,
        trip.end.offset.inMinutes,
        trip.amount,
        trip.commission,
        trip.payment.name,
      ],
    );
  }

  static Trip _read(Row row) {
    OffsetDateTime time(String field) => OffsetDateTime(
      DateTime.fromMillisecondsSinceEpoch(
        row['${field}_ms'] as int,
        isUtc: true,
      ),
      Duration(minutes: row['${field}_offset_min'] as int),
    );
    return Trip(
      id: row['id'] as String,
      start: time('start'),
      end: time('end'),
      amount: row['amount'] as int,
      commission: row['commission'] as int,
      payment: PaymentMethod.values.byName(row['payment'] as String),
    );
  }
}
