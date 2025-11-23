# boa

Boa JavaScript engine bindings for Dart, utilizing Rust FFI and the new Dart Native Assets feature.

This package allows you to execute JavaScript code within your Dart or Flutter application using the [Boa](https://boajs.dev/) engine, a Javascript engine written in Rust.

## Prerequisites

This package uses the experimental **Native Assets** feature.

- **Dart**: 3.10 or later
- **Flutter**: 3.38 or later

## Installation

Add `boa` to your `pubspec.yaml`:

```yaml
dependencies:
  boa:
    path: . # Or git/pub dependency
```

## Usage

Import the package and create a `BoaContext` to evaluate JavaScript code.

```dart
import 'package:boa/boa.dart';

void main() {
  // Create a new Boa runtime instance
  final boa = BoaContext();

  try {
    // Evaluate JavaScript code
    final result = boa.eval('1 + 2 * 3');
    print(result); // Output: 7

    // Evaluate more complex code
    final json = boa.eval('''
      const obj = {
        message: "Hello from Boa!",
        timestamp: Date.now()
      };
      JSON.stringify(obj);
    ''');
    print(json);
    
  } catch (e) {
    // Handle BoaExceptions (e.g., syntax errors, runtime errors)
    print('Error: $e');
  } finally {
    // Always dispose the context to free Rust-side resources
    boa.dispose();
  }
}
```

## How it Works

1.  **Native Assets**: This package includes a `hook/build.dart` script. When you run `flutter run` or `dart run`, the Dart/Flutter toolchain automatically executes this hook.
2.  **Rust Compilation**: The hook uses `native_toolchain_rust` to compile the embedded Rust crate (`rust/`) into a dynamic library for your target platform.
3.  **FFI Binding**: The Dart code uses `@ffi.DefaultAsset` and `@ffi.Native` to bind to the compiled Rust library without manual dynamic library loading.

## Development

To modify the Rust code:

1.  Edit files in `rust/src/`.
2.  Run your Dart/Flutter app again. The build hook will detect changes and recompile the Rust code.
