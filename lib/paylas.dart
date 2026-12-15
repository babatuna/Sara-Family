import 'package:flutter/services.dart';

const _kanal = MethodChannel('sara/paylas');

/// Telefonun paylaşma penceresini açar (bkz. MainActivity.kt).
Future<void> metinPaylas(String metin) => _kanal.invokeMethod('metin', metin);
