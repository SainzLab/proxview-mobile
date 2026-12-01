import '../core/utils/network_tool_validator.dart';

enum NetworkToolType {
  ping,
  traceroute,
  ipScan;

  String get label {
    switch (this) {
      case NetworkToolType.ping:
        return 'PING';
      case NetworkToolType.traceroute:
        return 'TRACEROUTE';
      case NetworkToolType.ipScan:
        return 'IP SCAN';
    }
  }

  String get fullTitle {
    switch (this) {
      case NetworkToolType.ping:
        return 'Ping';
      case NetworkToolType.traceroute:
        return 'Traceroute';
      case NetworkToolType.ipScan:
        return 'IP Scan';
    }
  }

  String get description {
    switch (this) {
      case NetworkToolType.ping:
        return 'Menguji konektivitas & latensi ke host target (IPv4 / IPv6).';
      case NetworkToolType.traceroute:
        return 'Melacak rute lompatan router (hops) dari server monitoring menuju host tujuan.';
      case NetworkToolType.ipScan:
        return 'Memindai daftar host aktif pada subnet menggunakan Nmap.';
    }
  }

  String get endpointPath {
    switch (this) {
      case NetworkToolType.ping:
        return '/tools/ping';
      case NetworkToolType.traceroute:
        return '/tools/traceroute';
      case NetworkToolType.ipScan:
        return '/tools/ipscan';
    }
  }

  String commandPreview(String rawTarget) {
    final target = rawTarget.trim().isEmpty ? '<target>' : rawTarget.trim();
    final ipv6 = NetworkToolValidator.looksLikeIpv6(target);
    switch (this) {
      case NetworkToolType.ping:
        return ipv6 ? 'ping -6 -c 4 $target' : 'ping -c 10 $target';
      case NetworkToolType.traceroute:
        return ipv6 ? 'traceroute -6 $target' : 'traceroute $target';
      case NetworkToolType.ipScan:
        return ipv6 ? 'nmap -6 -sn $target' : 'nmap -sn $target';
    }
  }
}

class NetworkToolResponseModel {
  final bool success;
  final String output;
  final String message;
  final int? statusCode;
  final bool isValidationError;
  final NetworkToolType? toolType;
  final String? target;
  final DateTime timestamp;

  NetworkToolResponseModel({
    required this.success,
    required this.output,
    required this.message,
    this.statusCode,
    this.isValidationError = false,
    this.toolType,
    this.target,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  factory NetworkToolResponseModel.fromJson(
    Map<String, dynamic> json, {
    int? statusCode,
    bool isValidationError = false,
    NetworkToolType? toolType,
    String? target,
  }) {
    return NetworkToolResponseModel(
      success: json['success'] == true,
      output: json['output']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      statusCode: statusCode,
      isValidationError: isValidationError || statusCode == 400,
      toolType: toolType,
      target: target,
    );
  }
}
