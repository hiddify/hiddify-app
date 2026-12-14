/// What the user chose for a link they add that is already a profile.
enum DuplicateProfileChoice {
  /// Select the profile that is there, and update it.
  useExisting,

  /// Add a new profile from the link, beside the one that is there; its name gets a number.
  addCopy,
}
