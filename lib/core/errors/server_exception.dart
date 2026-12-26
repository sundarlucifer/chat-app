/// A request the server refused or failed, for a reason the app doesn't
/// handle. `data` code throws this in place of SDK exceptions.
class ServerException implements Exception {
  const new();
}
