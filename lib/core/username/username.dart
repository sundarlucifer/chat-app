/// The username rule (Q51), for account creation and friend search.
library;

final _username = RegExp(r'^[a-z0-9_]{3,20}$');

/// The inline error for a value [isValidUsername] rejects.
const invalidUsernameMessage = 'Use 3–20 characters: a–z, 0–9 or _';

/// Whether [username], already lowercase and with no "@", is well formed.
bool isValidUsername(String username) => _username.hasMatch(username);
