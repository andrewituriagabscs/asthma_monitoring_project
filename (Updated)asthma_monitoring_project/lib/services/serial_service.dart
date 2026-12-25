import 'dart:typed_data';
import 'package:flutter_libserialport/flutter_libserialport.dart';

class SerialService {
  SerialPort? port;
  SerialPortReader? reader;

  bool connect(String portName) {
    port = SerialPort(portName);

    if (!port!.openReadWrite()) {
      return false;
    }

    port!.config
      ..baudRate = 115200
      ..bits = 8
      ..stopBits = 1
      ..parity = SerialPortParity.none;

    reader = SerialPortReader(port!);
    return true;
  }

  Stream<Uint8List>? get stream => reader?.stream;

  void disconnect() {
    reader?.close();
    port?.close();
  }
}
