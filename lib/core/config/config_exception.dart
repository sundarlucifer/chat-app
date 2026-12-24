/// The build was made without a usable config file.
class ConfigException implements Exception {
  const new(this.message);

  final String message;

  @override
  String toString() => 'ConfigException: $message';
}
