// Which pages a guest may open, and how to get back after signing in.

const authPaths = {'/login', '/register', '/forgot'};

/// Pages that only make sense with an account. Everything else is public.
/// (Portfolio and Learn stay open and show their own guest panel.)
bool needsAccount(String path) => path == '/profile' || path == '/notifications' || path.startsWith('/lesson/');

/// The `from` query value if it is a safe in-app destination, otherwise null.
String? safeReturnPath(String? from) {
  if (from == null || !from.startsWith('/') || from.startsWith('//')) return null;
  final path = Uri.tryParse(from)?.path;
  if (path == null || authPaths.contains(path) || path == '/splash' || path == '/welcome') return null;
  return from;
}

/// Location of an auth screen that remembers where to return to.
String authLocation(String route, String? from) =>
    Uri(path: route, queryParameters: from == null ? null : {'from': from}).toString();
