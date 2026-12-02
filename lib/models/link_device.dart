class LinkDevice {
  const LinkDevice({
    required this.name,
    required this.host,
    required this.port,
  });
  final String name;
  final String host;
  final int port;
  String get address => '$host:$port';
  factory LinkDevice.fromMap(Map<Object?, Object?> map) => LinkDevice(
    name: map['name'] as String,
    host: map['host'] as String,
    port: map['port'] as int,
  );
}
