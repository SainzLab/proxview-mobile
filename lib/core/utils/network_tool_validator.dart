class NetworkToolValidator {
  static final RegExp _dangerousChars = RegExp(r'''[;&|$`\s'"\\<>()]''');
  static final RegExp _domainPattern = RegExp(
    r'^(?=.{1,253}$)([a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\.)*[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$',
  );

  static bool looksLikeIpv6(String input) {
    final cleaned = input.trim().split('/').first;
    return cleaned.contains(':');
  }

  static bool isValidIpv4(String input) {
    final parts = input.split('.');
    if (parts.length != 4) return false;
    for (final part in parts) {
      if (part.isEmpty || part.length > 3) return false;
      final val = int.tryParse(part);
      if (val == null || val < 0 || val > 255) return false;
    }
    return true;
  }

  static bool isValidIpv6(String input) {
    if (!input.contains(':')) return false;
    final uri = Uri.tryParse('http://[$input]');
    return uri != null && uri.host.isNotEmpty;
  }

  static String? validateHostOrDomain(String raw) {
    final target = raw.trim();
    if (target.isEmpty) {
      return 'Masukkan alamat IPv4, IPv6, atau nama domain target terlebih dahulu.';
    }
    if (target.length > 253) {
      return 'Target terlalu panjang (maksimal 253 karakter).';
    }
    if (_dangerousChars.hasMatch(target)) {
      return 'Target mengandung karakter tidak diizinkan. Gunakan format IPv4, IPv6, atau domain.';
    }
    if (isValidIpv4(target) || isValidIpv6(target) || _domainPattern.hasMatch(target)) {
      return null;
    }
    return 'Target tidak valid. Hanya format IPv4, IPv6, atau domain yang diperbolehkan.';
  }

  static String? validateIpScanTarget(String raw) {
    final target = raw.trim();
    if (target.isEmpty) {
      return 'Masukkan alamat IP atau subnet target (contoh: 192.168.1.0/24).';
    }
    if (target.length > 253 || _dangerousChars.hasMatch(target)) {
      return 'Target tidak valid. Gunakan format IP atau IP/prefix (contoh: 192.168.1.0/24, 2001:db8::/64).';
    }

    final segments = target.split('/');
    if (segments.length > 2) {
      return 'Format subnet tidak valid. Gunakan satu tanda "/" (contoh: 192.168.1.0/24).';
    }

    final ipPart = segments[0];
    final prefixPart = segments.length == 2 ? segments[1] : null;

    if (isValidIpv4(ipPart)) {
      if (prefixPart != null) {
        final prefix = int.tryParse(prefixPart);
        if (prefix == null || prefix < 16 || prefix > 32) {
          return 'Prefix subnet IPv4 harus berada di rentang /16 s.d. /32.';
        }
      }
      return null;
    }

    if (isValidIpv6(ipPart)) {
      if (prefixPart != null) {
        final prefix = int.tryParse(prefixPart);
        if (prefix == null || prefix < 1 || prefix > 128) {
          return 'Prefix subnet IPv6 harus berada di rentang /1 s.d. /128.';
        }
      }
      return null;
    }

    return 'Target tidak valid. Gunakan format IP atau IP/prefix (contoh: 192.168.1.0/24, 2001:db8::/64).';
  }
}
