/// The links of a subscription the core could not read, which are not in the profile: how many, why the
/// first of them (the core's words, with no part of the link), and each of them, the first 200 when there
/// are more.
typedef SkippedLinks = ({int count, String reason, List<UnreadLink> links});

/// A link the core could not read: its place among the configs of the subscription, from 1 (0 when it is not
/// known), the name it has in the link (empty without one; not for a log), and why.
/// [file] is the file it is in, when several were added at once.
typedef UnreadLink = ({String? file, int number, String name, String reason});

/// Told when a profile is valid but some of its links were left out.
typedef SkippedLinksCallback = void Function(SkippedLinks skipped);
