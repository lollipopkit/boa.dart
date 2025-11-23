@ffi.DefaultAsset('package:boa/boa')
library boa;

import 'dart:convert' as convert;
import 'dart:ffi' as ffi;

import 'package:ffi/ffi.dart' as ffi_helpers;

final class BoaString extends ffi.Struct {
  external ffi.Pointer<ffi.Uint8> ptr;

  @ffi.IntPtr()
  external int len;

  @ffi.IntPtr()
  external int capacity;
}

@ffi.Native<ffi.Pointer<ffi.Void> Function()>()
external ffi.Pointer<ffi.Void> boa_new_runtime();

@ffi.Native<ffi.Void Function(ffi.Pointer<ffi.Void>)>()
external void boa_free_runtime(ffi.Pointer<ffi.Void> runtime);

@ffi.Native<
    ffi.Int32 Function(
      ffi.Pointer<ffi.Void>,
      ffi.Pointer<ffi.Uint8>,
      ffi.IntPtr,
      ffi.Pointer<BoaString>,
      ffi.Pointer<BoaString>,
    )>()
external int boa_eval(
  ffi.Pointer<ffi.Void> runtime,
  ffi.Pointer<ffi.Uint8> code,
  int codeLen,
  ffi.Pointer<BoaString> resultOut,
  ffi.Pointer<BoaString> errorOut,
);

@ffi.Native<ffi.Void Function(ffi.Pointer<BoaString>)>()
external void boa_string_free(ffi.Pointer<BoaString> s);

class BoaContext {
  BoaContext._(this._handle);

  factory BoaContext() {
    final handle = boa_new_runtime();
    if (handle == ffi.nullptr) {
      throw StateError('boa_new_runtime returned nullptr');
    }
    return BoaContext._(handle);
  }

  final ffi.Pointer<ffi.Void> _handle;

  String eval(String code) {
    final bytes = convert.utf8.encode(code);
    final codePtr = ffi_helpers.calloc<ffi.Uint8>(bytes.length);
    codePtr.asTypedList(bytes.length).setAll(0, bytes);

    final resultPtr = ffi_helpers.calloc<BoaString>();
    final errorPtr = ffi_helpers.calloc<BoaString>();

    String _readBoaString(ffi.Pointer<BoaString> p) {
      final s = p.ref;
      if (s.ptr == ffi.nullptr || s.len == 0) return '';
      final list = s.ptr.asTypedList(s.len);
      return String.fromCharCodes(list);
    }

    try {
      final status = boa_eval(
        _handle,
        codePtr,
        bytes.length,
        resultPtr,
        errorPtr,
      );

      if (status == 0) {
        final res = _readBoaString(resultPtr);
        boa_string_free(resultPtr);
        return res;
      } else {
        final msg = _readBoaString(errorPtr);
        boa_string_free(errorPtr);
        throw BoaException(status, msg);
      }
    } finally {
      ffi_helpers.calloc.free(codePtr);
      ffi_helpers.calloc.free(resultPtr);
      ffi_helpers.calloc.free(errorPtr);
    }
  }

  void dispose() {
    if (_handle != ffi.nullptr) {
      boa_free_runtime(_handle);
    }
  }
}

class BoaException implements Exception {
  BoaException(this.code, this.message);
  final int code;
  final String message;

  @override
  String toString() => 'BoaException(code=$code, message=$message)';
}
