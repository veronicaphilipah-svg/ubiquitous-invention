// Run this once after downloading the project:  dart tool/setup.dart
// It adds the Android and iPhone folders, the app name, the photo
// permissions and the app icon. It is safe to run again.
import 'dart:io';

const appName = 'Day to Day Assistant';

Future<void> run(String program, List<String> args) async {
  stdout.writeln('\n> $program ${args.join(' ')}');
  final p = await Process.start(program, args, runInShell: true, mode: ProcessStartMode.inheritStdio);
  final code = await p.exitCode;
  if (code != 0) {
    stderr.writeln('\nThat step did not work. Read the message above, fix it, then run this again.');
    exit(code);
  }
}

void change(String path, String Function(String) edit) {
  final f = File(path);
  if (!f.existsSync()) {
    stderr.writeln('Could not find $path, so it was skipped.');
    return;
  }
  f.writeAsStringSync(edit(f.readAsStringSync()));
}

Future<void> main() async {
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Open the project folder first (the one with pubspec.yaml), then run: dart tool/setup.dart');
    exit(1);
  }
  await run('flutter', ['create', '--platforms=android,ios', '--org', 'com.daytodayassistant', '--project-name', 'day_to_day_assistant', '.']);

  change('android/app/src/main/AndroidManifest.xml', (s) => s.replaceFirst(RegExp(r'android:label="[^"]*"'), 'android:label="$appName"'));
  change('ios/Runner/Info.plist', (s) {
    s = s.replaceFirstMapped(RegExp(r'(<key>CFBundleDisplayName</key>\s*<string>)[^<]*'), (m) => '${m[1]}$appName');
    const reasons = {
      'NSCameraUsageDescription': 'Take photos of products, your gate or your profile.',
      'NSPhotoLibraryUsageDescription': 'Choose photos of products, your gate or your profile.',
    };
    for (final e in reasons.entries) {
      if (!s.contains(e.key)) s = s.replaceFirst('<dict>', '<dict>\n\t<key>${e.key}</key>\n\t<string>${e.value}</string>');
    }
    return s;
  });

  await run('flutter', ['pub', 'get']);
  await run('dart', ['run', 'flutter_launcher_icons']);
  stdout.writeln('\nAll set. Connect a phone or start an emulator, then run: flutter run');
}
