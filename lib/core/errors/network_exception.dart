/// A request or connection that failed because of the network (Q59).
///
/// `data` code throws this in place of SDK exceptions that the error mapper
/// can't recognise by type.
class NetworkException implements Exception {
  const new();
}
