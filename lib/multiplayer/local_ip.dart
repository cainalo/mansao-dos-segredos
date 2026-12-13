/// Descoberta do IP do anfitrião na rede Wi-Fi local.
library;

import 'dart:io';

/// Melhor palpite do IP local (rede privada) deste aparelho, ou `null`
/// se nenhuma interface adequada for encontrada — nesse caso a tela do
/// anfitrião pede o IP manualmente, como reserva.
Future<String?> detectLocalIp() async {
  try {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    );
    final candidates = <String>[];
    for (final interface in interfaces) {
      for (final address in interface.addresses) {
        if (isPrivateIpv4(address.address)) candidates.add(address.address);
      }
    }
    if (candidates.isEmpty) return null;
    // Wi-Fi doméstico costuma ser 192.168.x.x; prefira esse.
    candidates.sort((a, b) {
      int rank(String ip) => ip.startsWith('192.168.')
          ? 0
          : ip.startsWith('10.')
          ? 1
          : 2;
      return rank(a).compareTo(rank(b));
    });
    return candidates.first;
  } catch (_) {
    return null;
  }
}

bool isPrivateIpv4(String ip) {
  final parts = ip.split('.').map(int.tryParse).toList();
  if (parts.length != 4 || parts.any((p) => p == null)) return false;
  final a = parts[0]!;
  final b = parts[1]!;
  return a == 10 || (a == 172 && b >= 16 && b <= 31) || (a == 192 && b == 168);
}
