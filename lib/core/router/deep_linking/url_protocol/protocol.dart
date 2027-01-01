abstract class ProtocolHandler {
  void register(String scheme, {String? executable, List<String>? arguments});

  void unregister(String scheme);

  /// The command of a handler: [executable] and [arguments], each quoted. Without its quotes, a path with a space
  /// (`C:\Program Files\...`) starts `C:\Program.exe` when there is one (#3211).
  static String command(String executable, List<String> arguments) => [
    '"$executable"',
    for (final argument in arguments) '"${argument.replaceAll('%s', '%1').replaceAll('"', r'\"')}"',
  ].join(' ');

  List<String> getArguments(List<String>? arguments) {
    if (arguments == null) return ['%s'];

    if (arguments.isEmpty && !arguments.any((e) => e.contains('%s'))) {
      throw ArgumentError('arguments must contain at least 1 instance of "%s"');
    }

    return arguments;
  }
}
