/// The links of a subscription the core could not read, which are not in the profile: how many, and why
/// the first of them (the core's words, with no part of the link).
typedef SkippedLinks = ({int count, String reason});

/// Told when a profile is valid but some of its links were left out.
typedef SkippedLinksCallback = void Function(SkippedLinks skipped);
