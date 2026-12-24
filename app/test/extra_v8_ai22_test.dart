// AI22 (ronde 8): the row "huishouden" on "Nog te doen op deze telefoon"
// only when the move file shows that the old phone was linked: the file
// carries its install tag (syncTag), which only the household link makes.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/ui/new_phone_todo.dart';

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Settings _home() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

void main() {
  setUp(_prefs);

  test('the row only when the old phone was linked and this one is not', () {
    expect(
        householdRowDue(linkingExists: true, wasLinked: true, linkedHere: false),
        isTrue);
    expect(
        householdRowDue(
            linkingExists: true, wasLinked: false, linkedHere: false),
        isFalse,
        reason: 'a file without syncTag: no household row');
    expect(
        householdRowDue(linkingExists: true, wasLinked: true, linkedHere: true),
        isFalse);
    expect(
        householdRowDue(
            linkingExists: false, wasLinked: true, linkedHere: false),
        isFalse);
  });

  test('a file from a linked phone sets the mark; one from an unlinked '
      'phone does not', () async {
    // The old phone, once linked: it has its install tag.
    await _home().save();
    await SharedPreferencesAsync().setString('sync_tag_v1', '1a2b3c4d');
    final linked = await buildPhoneMoveFile(note: 'n');
    expect(readPhoneMoveFile(linked).extras['syncTag'], '1a2b3c4d');
    // An old phone never linked.
    _prefs();
    await _home().save();
    final alone = await buildPhoneMoveFile(note: 'n');
    expect(readPhoneMoveFile(alone).extras['syncTag'], isNull);

    // The new phone reads the linked one's file.
    _prefs();
    await applyPhoneMove(readPhoneMoveFile(linked));
    expect(await phoneMoveTodoDue(), isTrue);
    expect(await phoneMoveWasLinked(), isTrue);
    // Closing the card ends the mark too.
    await closePhoneMoveTodo();
    expect(await phoneMoveWasLinked(), isFalse);

    // Another new phone reads the unlinked one's file: no mark.
    _prefs();
    await applyPhoneMove(readPhoneMoveFile(alone));
    expect(await phoneMoveTodoDue(), isTrue);
    expect(await phoneMoveWasLinked(), isFalse);

    // A later file without syncTag takes an old mark away.
    _prefs();
    await SharedPreferencesAsync().setString(phoneMoveWasLinkedKey, '1');
    await applyPhoneMove(readPhoneMoveFile(alone));
    expect(await phoneMoveWasLinked(), isFalse);
  });
}
