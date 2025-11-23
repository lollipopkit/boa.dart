import 'dart:convert';
import 'dart:ffi' as ffi;
import 'dart:io';

import 'package:native_assets_cli/native_assets_cli.dart';
import 'package:native_toolchain_rust/native_toolchain_rust.dart';

String? _patchLegacyConfig(List<String> args) {
  final configArg =
      args.firstWhere((arg) => arg.startsWith('--config='), orElse: () => '');
  if (configArg.isEmpty) return null;

  final configPath = configArg.substring('--config='.length);
  final file = File(configPath);
  if (!file.existsSync()) return null;

  final raw = jsonDecode(file.readAsStringSync());
  if (raw is! Map || raw.containsKey('target_os')) {
    return raw is Map ? raw['out_file'] as String? : null;
  }

  final config = (raw['config'] as Map?) ?? const {};
  final extensions = (config['extensions'] as Map?) ?? const {};
  final codeAssets = (extensions['code_assets'] as Map?) ?? const {};
  final macos = (codeAssets['macos'] as Map?) ?? const {};

  final supported = <String>[NativeCodeAsset.type];

  final targetOs = (codeAssets['target_os'] as String?) ??
      (Platform.isMacOS
          ? 'macos'
          : Platform.isLinux
              ? 'linux'
              : Platform.isWindows
                  ? 'windows'
                  : Platform.operatingSystem);

  final targetArch =
      (codeAssets['target_architecture'] as String?) ?? _hostArchitecture();
  final linkMode =
      (codeAssets['link_mode_preference'] as String?) ?? 'dynamic';

  final outFile = raw['out_file'] as String?;
  final outDirPath = (raw['out_dir_shared'] as String?) ??
      Directory.systemTemp.createTempSync('boa_native_assets').path;
  Directory(outDirPath).createSync(recursive: true);

  final patched = <String, Object?>{
    'out_dir': outDirPath,
    'package_name': raw['package_name'] ?? 'boa',
    'package_root': raw['package_root'] ?? Directory.current.path,
    'target_os': targetOs,
    'target_architecture': targetArch,
    'link_mode_preference': linkMode,
    'version': '1.5.0',
    'build_mode': 'release',
    'build_asset_types': [NativeCodeAsset.type],
    'supported_asset_types': supported,
    'linking_enabled': config['linking_enabled'] ?? false,
    if (targetOs == 'macos' && macos['target_version'] != null)
      'target_macos_version': macos['target_version'],
  }..removeWhere((_, value) => value == null);

  file.writeAsStringSync(jsonEncode(patched));
  return outFile;
}

String _hostArchitecture() {
  switch (ffi.Abi.current()) {
    case ffi.Abi.androidArm:
    case ffi.Abi.androidArm64:
    case ffi.Abi.fuchsiaArm64:
    case ffi.Abi.iosArm:
    case ffi.Abi.iosArm64:
    case ffi.Abi.linuxArm:
    case ffi.Abi.linuxArm64:
    case ffi.Abi.macosArm64:
    case ffi.Abi.windowsArm64:
      return 'arm64';
    case ffi.Abi.androidIA32:
    case ffi.Abi.linuxIA32:
    case ffi.Abi.windowsIA32:
      return 'ia32';
    case ffi.Abi.androidX64:
    case ffi.Abi.fuchsiaX64:
    case ffi.Abi.linuxX64:
    case ffi.Abi.macosX64:
    case ffi.Abi.windowsX64:
      return 'x64';
    default:
      return 'x64';
  }
}

Future<void> main(List<String> args) async {
  try {
    final legacyOutFile = _patchLegacyConfig(args);
    BuildConfig? lastConfig;
    await build(args, (BuildConfig config, BuildOutput output) async {
      lastConfig = config;
      final builder = RustBuilder(
        package: 'boa',
        cratePath: 'rust',
        buildConfig: config,
        useNativeManifest: false,
      );

      await builder.run(output: output);
    });

    if (legacyOutFile != null && lastConfig != null) {
      final generated = File.fromUri(
          lastConfig!.outputDirectory.resolve('build_output.json'));
      if (generated.existsSync()) {
        final legacyFile = File(legacyOutFile);
        legacyFile.parent.createSync(recursive: true);
        generated.copySync(legacyFile.path);
      }
    }
  } catch (e, st) {
    stderr.writeln('Error building boa native assets: $e');
    stderr.writeln(st);
    exit(1);
  }
}