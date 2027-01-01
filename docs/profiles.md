# Profiles

A profile is a subscription link (remote) or a pasted config (local). The app keeps the list in its
database and one config file per profile; the core does all the parsing. Only the active profile is
connected.

## Files

| File | What it holds |
|---|---|
| `lib/features/profile/notifier/profile_notifier.dart` | `AddProfileNotifier` (`addClipboard`, `addFiles`, `addManual`, `addConfig`), `UpdateProfileNotifier` |
| `lib/features/profile/notifier/profiles_update_notifier.dart` | `ForegroundProfilesUpdateNotifier`: automatic updates |
| `lib/features/profile/notifier/active_profile_notifier.dart` | `activeProfileProvider` |
| `lib/features/profile/data/profile_repository.dart` | `ProfileRepositoryImpl`: `upsertRemote`, `addLocal`, `offlineUpdate`, `validateConfig`, `generateConfig` |
| `lib/features/profile/data/profile_parser.dart` | `ProfileParser`: download, headers, name, update interval, usage info, `profileOverride` |
| `lib/features/profile/data/profile_data_source.dart` | `ProfileDao` (drift) |
| `lib/features/profile/data/profile_path_resolver.dart` | `configs/<id>.json` and the temporary `configs/<id>.tmp.json` |
| `lib/features/profile/data/subscription_identity.dart` | the User-Agent and `x-hwid` sent with a download |
| `lib/features/profile/model/profile_entity.dart` | `ProfileEntity` (`remote`, `local`), `UserOverride`, `SubscriptionInfo` |
| `lib/utils/link_parsers.dart` | `LinkParser`: which text is a subscription link, or a list of them (`list`) |
| `lib/features/profile/add/profile_files.dart` | `addProfileFiles`: several picked or opened files, one after another; `addEach`: the loop, for a list of links too |
| `lib/features/profile/add/opened_files.dart`, `opened_file_reader.dart` | files the system opens with the app (channel `com.hiddify.app/opened_files`) |
| `android/.../OpenFileActivity.kt` | Android: takes a file opened with the app (`ACTION_VIEW`, `content://`) |
| `windows/runner/opened_files.cpp` | Windows: a file path given to `Hiddify.exe`, handed to the running copy |

## Adding

Every way in ends in `AddProfileNotifier.addClipboard(raw)`: the paste button, a file, a QR code,
a deep link (`hiddify://import/…`, after a confirmation dialog that names the host; opening the same link again asks again), and the import
from another device on the local network (below). The manual form calls `addManual`; its name field
is optional (`AddProfileManual`): left empty, the name comes from the subscription as for a pasted
link (`ProfileParser.parse`: `profile-title`, `content-disposition`, the link's `#fragment`, the last
part of its path without the query, which may carry a token, or its host when it has no path, else "Remote Profile").

### Several links in one text

A text that is a list of subscription links and nothing else (http(s) links and import deep links,
`LinkParser.list`), however they are spaced or indented, adds a remote profile for each, updated by itself
(`AddProfileNotifier._addLinks`). `_addText` tells it for every way in (clipboard, QR code, file, another device), after an encodify
text is decoded.

- A link is added once, also when only its name (`#fragment`) differs. A name may have spaces.
- The first link that is added becomes the active profile; the others do not (`upsertRemote` without `activate`).
- A link that is a profile already is updated, with no question: not one dialog for each.
- `https://a.com/sub#My VPN https://t.me/channel` on one line may be one link whose name holds another, or two:
  `SeveralLinksDialog` asks (`LinkParser.nameMayHoldLink`).
- Cancel ends the add, one typed by hand (`addManual`) too: links that are not added yet are not (`addEach`'s `cancelled`).
- One that fails does not stop the others: a toast tells how many were added, and the place in the list and the host
  of the failed ones. When all fail, the first failure is shown.
- More than `AddProfileNotifier.maxLinks` (20) add nothing, and an error says so: the text may be a stranger's.
- A link opened from outside is always one link (its spaces come escaped), the one whose host was confirmed.

A text with anything else in it (a server's link, a config, a `#profile-title` line, an HTTP proxy
that `HttpProxyLink.mayBeProxy` tells) is one local profile: `ProfileParser.expandLinks` puts the content of each
subscription link line in its place. It keeps the servers, not the links, so it is not updated; a link that can not be
downloaded is left out. A pasted text with no sign of a link or a config is told to be plain text
(`ReceivedKind.text`).

### From another device on the local network

A TV or a computer can receive a link from another device on the same network.
`PhoneImport` (`phone_import_notifier.dart`) runs a `PhoneImportServer` while something watches
it: the add profile sheet on Android TV, or `ReceiveLinkDialog` on desktop, opened from the
sheet's "Other device" button (so a computer listens, and its firewall may ask, only on request).
The server listens on the LAN address at a random port and a 6-digit secret path, locks after 10
wrong tries, checks `Host`, and serves a page without script. `PhoneImportPanel` shows its QR code
and the address to type; `receiverText` picks the TV texts (`fromPhone`) or the computer's
(`fromDevice`). What arrives is only offered (`PhoneEntryDialog`), never imported by itself.

The sender is the share dialog's "Send to another device" (`_SendToDevice` in
`qr_code_dialog.dart`, `sendLinkToTv` in `send_to_tv.dart`): a phone scans the receiver's code, a
computer types the address it shows (`parseTvImportCode` takes it without `http://`). A TV does
not send. Any browser on the network can also open the address and send through the page.

1. `_unwrapEncoded`: a text that is not a link is tried with the core's `EncodifyDecode`; a locked
   one asks for its password. A config the share dialog encrypted ("Lock: All") is shared without `henc://`: the
   core puts it back when the text opens with the app key, here and in `Parse`, so the same text also works as
   the body of a subscription link.
2. A link encrypted with the app key (`isEncryptedLink`, then the core's `ConfigInspect`) →
   `upsertRemote`.
3. Several subscription links and nothing else → step 4 for each (above).
4. A subscription link (`LinkParser.parse`: http(s), or `hiddify://`, `clash://`, `sing-box://`, …
   with `?url=`) → `upsertRemote`, with the name from the link's fragment.
5. Anything else is content → `addLocal`.

`ProfileRepositoryImpl.upsertRemote`:

1. Finds the existing profile: by id when an update gives `profileId` (two profiles may share a link),
   otherwise with `ProfileDao.getByUrl`, the same link in any letter case. When the user adds a link that is
   already a profile (`onDuplicate`), `DuplicateProfileDialog` asks: **Use existing** (the default; that
   profile is selected and updated) or **Add a copy** (a new profile with a new id). The answer is asked once
   per add (`AddProfileNotifier._askDuplicate`) and holds for the download again with the credentials the
   server asks for (`replaces`), so a copy stays a copy. The id is that profile's, or a new UUID.
2. `ProfileParser.addRemote` or `updateRemote` downloads into `configs/<id>.tmp.json`:
   the core's `FetchUrl` (a Chrome TLS fingerprint), which tries its ways in turn: while connected the
   connection first (`HiddifyCoreService.connectionRoute`, see [core-link.md](core-link.md)),
   then directly, then the fallbacks; at most `downloadAttempts` (2) rounds. When the device's DNS has no
   address for the server, or only that of a filter's page, the core asks an encrypted DNS (`fetch_dns.go` in hiddify-core), unless the
   direct DNS in the settings is `local`. An answer with fewer than 3
   usable proxies, none, or a refusal (4xx, but 401, 407 and 429) makes the core ask again as
   `fallbackUserAgents` (Happ, mihomo, v2rayNG; `FetchUrlRequest.other_user_agents`), all at once, and keep the
   answer with the most usable proxies; the first one stays on a tie. Entries that only carry a message (on
   `0.0.0.0`, `127.0.0.1` or port 1) do not count, and a proxy that is there more than once, under
   any name, counts once. Not for GitHub, and not when the user set a user agent in the settings. Lines that are
   themselves subscription links are fetched too.
   The core, which reads what was downloaded (`Parse`), leaves out a proxy that repeats one before it: the same name,
   options and hops (hiddify-core `dropRepeatedProxies`). The same server under another name stays, as names carry
   messages and the filters pick by them; the filter can leave those out.
3. Headers are read from the HTTP response and from `#key: value` lines at the top of the body
   (`populateHeaders`, only `allowedProfileHeaders`). The response's value wins unless it is blank; of a header
   sent more than once, the first value that is not blank counts. They give the name (`profile-title`, …),
   `subscription-userinfo` (traffic and expiry; only `upload` and `download` are required — an omitted
   `total` means unlimited and an omitted `expire` means no expiry), `profile-update-interval` (hours, 1–8760) and
   profile overrides (`fragment`, `keep-top`, `extra-security`, `block-quic`). The user's own choice of extra
   security, the unblocker or neither for the profile wins over `extra-security` (see
   [settings.md](settings.md), "A chain per subscription").
4. `validateConfig`: `HiddifyCoreService.validateConfigByPath` sends the options with this profile's
   overrides, asks the core to `Parse` the temporary file, and puts the connection's options back. **The core writes `configs/<id>.json`.** A parse error
   becomes `ProfileFailure.invalidConfig`, shown with what was received. A content locked with a password (the share dialog's
   opening password; one locked for this device's HWID opens by itself) comes back with `need_password`: `askPassword`
   asks the user (`PasswordDialog`) and the same download is read again with it. The password that opened it is kept in
   `UserOverride.openingPassword`, and every later update sends it, also one nobody attends; when it no longer opens the
   content, an update by hand asks again and the others fail. A config without a proxy server
   is such an error too, so an update that came empty leaves the stored config as it was.
   Share links, Clash proxies and Xray outbounds the core can not read next to others it can are left out of
   the profile, and so is a Clash proxy that connects through one of them: `Parse` tells how many, why the
   first (`skipped_links`, `skipped_reason`), and the number, name and reason of each, up to 200 (`skipped`; the
   number counts the configs, not the lines of the file, and is 0 when it is not known; the name is not logged). `onSkipped` carries it
   to `AddProfileNotifier` and `UpdateProfileNotifier`, and the toast of an add or a single update says so,
   with a Details button that lists them (`SkippedLinksDialog`). A background or bulk update
   only logs it. An optional field of a link that can not be read (`fm`, `dialMode`, ...) does not
   leave the server out: it runs without the field, and the "Errors" of the proxy's details name it with the reason
   (`OutboundInfo.field_errors`).
5. `ProfileParser.withServerless` reads the stored config: when every outbound is `direct`, at least
   one is masked (`finalmask` or `tls_fragment`) and there is no endpoint, the profile gets the
   `serverless: true` header, and the profile tile shows a small "Serverless" mark (`ServerlessMark`);
   otherwise the header is removed. A subscription's own `serverless` header counts only when the
   stored config can not be read (an encrypted one). The same runs after a local add and an offline edit.
6. The database row is inserted (a new profile is made active when `activate` is given; a name that is taken gets a number,
   `Name (2)`, `Name (3)`, …) or updated (`active` and `pinned`
   are kept). The temporary file is deleted.

### From files

The File button picks one or more files (`pickProfileFiles`); `AddProfileNotifier.addFiles` adds
them one after another in one loading state (`addProfileFiles`), since an add may ask for a password or
OpenVPN credentials and the core parses one profile at a time. A text file goes the `addClipboard` way, also with several links in it;
a `.zip` becomes one profile of all its files (`readZipText`), named after the zip. A failed file does
not stop the others: when some were added, a toast names the failed ones; when none was, the first
failure is shown. A picked image (`qrImageExtensions`: png, jpg, bmp, gif, webp) is not a file
profile: `QrImageNotifier.image` reads the QR codes in it, and each code is added as a text in the
same `addFiles` as the other picked files (the sheet closes on the first success, so a separate add
would leave the rest unadded).

### From QR codes on desktop

A desktop has no camera, so its QR button reads the codes on the screen (`QrImageNotifier.screen`,
`lib/features/qr_image/data/*_screen_capture.dart`; macOS asks for screen recording once,
`Preferences.screenRecordingAsked`). Linux uses the Screenshot portal; where there is none (Xfce, MATE,
a bare window manager) it reads the whole X11 screen through the `screen` method of the
`hiddify/clipboard` channel, and on Wayland without the portal it says the desktop cannot
(`ScreenCaptureUnsupported`). The clipboard button, and Ctrl+V / ⌘V anywhere in the app (`ShortcutWrapper` opens the add sheet with
`paste`) or in the add sheet (`addFromClipboard`), take the clipboard's text, or else the QR image on it (`QrImageNotifier.clipboard`;
on Linux through the `hiddify/clipboard` channel in `linux/my_application.cc`). An image with several
codes shows `QrCodesDialog` to pick which to add.

Files opened with the app from outside ("Open with", a tap in a file manager or a chat, a double click
in Explorer) take the same way, after a confirmation that lists their names
(`BottomSheetsNotifier.showAddProfileFiles`):

- **Android:** `OpenFileActivity` (translucent, its own task) takes an `ACTION_VIEW` of a `content://`
  file with a profile-like MIME type (OpenVPN, zip, `text/plain`, `application/octet-stream`; no
  system type exists for `.conf`/`.ovpn`), reads it at once (up to 8 MiB) while the read grant lasts,
  keeps it in `OpenedFiles` and brings up `MainActivity` with no data, so Flutter's deep linking does
  not see a route.
- **Windows:** the installer (`inno_setup.sas`) and the MSIX manifest offer Hiddify in "Open with" for
  `.ovpn`, `.conf` and `.zip`, never as the default. `Hiddify.exe <path>` hands the path to the running
  copy with `WM_COPYDATA` (`kOpenedFileMessageId`) and leaves; with none running it starts and keeps it.
- Dart (`OpenedProfileFiles`) takes them with `take` once the intro is done and the root navigator is
  up, and again when native code says `opened`.

## Deleting

`ProfilesNotifier.deleteProfile` removes the profile and its config file; deleting the active one disconnects and
makes the one updated last active (`ProfileDao.deleteById` reads itself which one is active, as the user may choose
another during the disconnect). A failure is shown in a dialog. An unblocker or extra security hop that took its proxies from the deleted profile
(`ConfigOptions.unblockerProfileId`, `extraSecurityProfileId`) takes the active profile instead, read from the
database, as `activeProfileProvider` may still have the deleted one. `ChainProfileNotifier` does the same for a hop
with no profile, or one that is gone, whenever the active profile changes; `bootstrap.dart` keeps it listened to.

## Updating

- **By hand:** `UpdateProfileNotifier.updateProfile` → `upsertRemote(profile.url, profileId: profile.id)`; when the
  profile is active, the connection is reloaded. While a bulk update has the profile, the tap joins that one, which
  then asks for what it needs and tells how it ended, as the user's own does.
- **Automatically:** `ForegroundProfilesUpdateNotifier` looks every 15 minutes, only while the app is
  in the foreground. A remote profile is due when its update interval has passed since its last
  update; a profile without an interval is never updated on its own. Updates run one after another,
  because the core does not parse two profiles at once. A profile that has failed for 3 days is
  skipped until it is updated by hand ("update all" ignores that). The days run from its first failure
  to its last one (`failuresAfter`), and a run of a device that is offline counts for
  nothing. It is online when another profile was updated, when a server answered over https, whatever it said
  (`ProfileFailure.isAnswer`), or when a page that answers 204 to everyone does (`_isOnline`). The summary of "update all" offers the profiles
  that failed that long for deleting, and at once the ones that are gone (404 or 410 over https: `ProfileFailure.saysGone`, `ProfilesUpdateRun.gone`), none
  checked, and asks before it deletes. An update by hand of a profile that is gone offers the same in its
  failure dialog (`DownloadFailureDialog.gone`).
- **In the list:** each remote profile in the profiles list (`ProfileTile`, not the home card) shows
  how long ago it last updated, short beside its name (`ProfileUpdatedAgo`: an icon and `2m`, `3h`,
  `5d`; the whole sentence of `profileUpdatedAgo` on hover), so one that keeps failing stands out.
- **Editing the config:** the details page saves with `offlineUpdate`, which validates the new
  text the same way.
- **OpenVPN, SSTP and OpenConnect credentials when added:** a config added as content, or from a subscription link,
  is asked for a user name and password before it is parsed (`AddProfileNotifier._withOvpnCredentials`; for a link, the
  `completeContent` of `upsertRemote`, called on the downloaded content of a new profile only, never on an update) when it does not carry them:
  an `.ovpn` with a bare `auth-user-pass` (`ProfileCredentials.ovpnNeedsCredentials`), or a sing-box
  JSON, whole or one endpoint alone, with an `openvpn-client`, `sstp-client` or `openconnect` endpoint and no
  `username` (`ProfileCredentials.vpnJsonNeedsCredentials`; an OpenVPN `static_key` endpoint, an
  SSTP one with `eap_tls`, and an OpenConnect one with a `cookie`, `form_entries` or a client certificate are not asked for). Comment lines before the JSON
  (`#profile-title: …`) are skipped and kept. The answer is written into the profile. A subscription with several such
  JSON endpoints is not asked for, as they may not share an account. Cancelling adds the profile
  without them, and `OvpnPrompt` asks when the server refuses the connection.
- **OpenVPN, SSTP and OpenConnect answers:** what the user gave an endpoint (`OvpnPrompt`: credentials, or trust in a
  server certificate the profile does not trust) is carried into each update where the server sends none
  (`ProfileCredentials.carryOvpnEdits`). Trusting a certificate puts the endpoint's certificate authority
  aside; its digest is kept beside the config (`OvpnTrustStore`, `configs/<id>.ovpn-trust`). An update
  keeps the trust while the server sends that same authority; once it sends another one, the new one is
  used, and the user is asked again only if it does not verify the server either.
- **OpenVPN asked for a chain hop:** an endpoint of the profile the unblocker or extra security takes its
  proxies from shows in the core as `<tag> § 🔓 Unblocker · Profile` (`chainProfileMemberOf`). `OvpnPrompt`
  asks for it too, names that profile in the dialog, saves the answer in that profile under the endpoint's
  own tag, and reconnects the active profile, whose config the core builds with the hop's profile again.
- **The same OpenVPN answer again:** it changes no config, and a hot reload of an unchanged config does nothing,
  so `OvpnPrompt` restarts the core then (`ConnectionNotifier.reconnect(restart: true)`).
- **Filter:** the profile settings (details) page has one tile (`ProfileFilterSection`) that opens
  `KeepTopDialog`, the one place for keep top and every filter (see
  [proxies-and-stats.md](proxies-and-stats.md#filter)); the profile's menu opens it too.
  Names, protocols and countries (by the flag in the name) each include ("only these") or exclude
  ("remove these"); insecure proxies and duplicates (the same options under another name) can be
  removed. It is stored in `UserOverride` (`keepNames`, `dropNames`, `keepProtocols`,
  `dropProtocols`, `keepCountries`, `dropCountries`, `dropInsecure`, `dropDuplicates`) and sent as the user's own override keys
  (`ProfileParser.filterOverride`; a subscription never sets them). The core applies it each time
  it builds the config (hiddify-core `config.FilteredProxies`), so it holds after every update, by hand or
  automatic (both reconnect the active profile), without downloading again; a filter that leaves no proxy runs them all. Saving a changed filter
  of the active profile reconnects (`ProfileDetailsNotifier._applyFilter`, which compares all the profile makes the core do). A name pattern is a
  regular expression without case (Go RE2 in the core), or plain text when it is not a valid one.
  The file keeps every proxy, and so does the list of the config editor, which is what a save writes: the
  list marks the ones the filter leaves out ("Filtered out") and says how many, as the filter is edited.
  The app works that out itself (`filterProfile`), with the rules of `config.FilteredProxies`,
  `config.ChosenProxies` and `config.KindProxies`; what only the running core knows (the fastest, their pings,
  the regions by IP) is not marked. A rule changed in the core is changed there too, with a case in
  `test/features/profile/config_editor/profile_filter_cases.json`. The cards show a proxy's name without the
  number that keeps tags apart (`name § 3`), as the proxies page does.
- **Searching the proxies of a profile:** while the search of the config editor is open, the details
  page hides its settings, so the results get the whole page above a phone's keyboard
  (`ConfigEditor.searching`, which the page owns). The settings stay in the tree: what was typed in
  them is kept, and a save they refuse (an empty name) closes the search to show the error.
- **Adding proxies to a profile:** "Add proxy" in the config editor (`ConfigEditor`) takes proxy
  links from a QR code (not on desktop or a TV) or the clipboard, or opens the protocol picker. The
  links go to the core's `Parse` as content (`HiddifyCoreService.parseContent`, nothing is saved;
  a protected profile is refused, since its sealed fields only open in that profile);
  `ConfigDocument.importFrom` appends its proxies and endpoints, leaving out groups and the
  built-in outbounds (`isEditableOutbound`), with a number on a tag that is taken. The profile
  changes when it is saved. On a remote profile the next update from the subscription replaces
  these edits, as it does every edit.
- **Aether:** it is in the protocol picker with the others (`aetherType`), and `AetherWizardPage` is a wizard like
  theirs (`WizardScaffold`) for a free WARP proxy: WireGuard, MASQUE, or one inside the other, with its transport,
  exit country, obfuscation, endpoint, scan depth, IP version and server name. The core has no Aether type:
  `AetherSettings.link` makes an `aether://` link of the choices and the core reads it (ray2sing's `aether.go`) into
  WARP endpoints, so a new choice needs a parameter there first. One endpoint opens in the editor as a draft, as
  every new proxy does; a tunnel inside another is added as two endpoints. A setting the chosen protocol does not
  use is hidden and left out of the link: the core refuses some mixes, such as `handshake_via` over HTTP/2 or IPv6.
  The terms of WARP, and of Psiphon when the exit country of MASQUE alone needs it, are asked first
  (`askChainConsent`).
- **Renaming or removing a proxy:** the `detour`s, group members and `default`s that name it follow the new
  name, or go with it (`ConfigDocument.retarget`): a reference to no proxy fails the start of the whole
  profile. The message of a removal says when others connected through it, and its undo restores them. The
  JSON view keeps the last good value of a proxy while a field the form reads has the wrong type
  (`wrongTypeField`).
- **Sharing as links:** a profile without a subscription link, or one proxy, is shared as its configuration or as share
  links (`ShareFormat` in `qr_code_dialog.dart`). The links come from the core's `ExportLinks` and start as they are,
  so that other apps read them; they can be locked, sealed and disguised like a config, for Hiddify alone. Of the
  disguises, `base64` (`base64Text`, made in Dart) is for both and is the one other apps read: it is not sealed for the
  app, and a JSON is minified first. A text that is locked whole or has an opening password is base64 already, and
  stays as it is. The core reads each
  link again and compares it: options that links have no place for, and proxies without a link, are told above the
  result. A subscription, whose link is shared already, and an encrypted profile are not offered as links.
- **Sharing one proxy:** the ⋮ menu of a proxy in the config editor has "Share" (`singleProxyConfigOf`): the
  same dialog as the proxies page (copy JSON, QR, save), with that proxy alone and the proxies it dials through.
  A protected profile has no "Share" there (`ConfigEditor.canShare` from `ProfileLock.canShareConfig`), as on
  the proxies page.
- **Sharing or editing a running proxy** (`ProxyInfoDialog`, `RunningProxyConfig` in `single_proxy_config.dart`):
  its tag is not looked up in the saved profile. A proxy that an update renamed or renumbered keeps the tag it
  runs with (hiddify-core `StableProxyTags`), and another one may have that tag in the file. The core's
  `TagInProfile` tells its tag in the saved profile by its options. A proxy of a chain hop's profile is looked
  up the same way in that profile (`chainProfileMemberOf`), whose updates do not reconnect, and is not shared when either profile is protected. One the
  profile no longer has is an error, never another proxy.
- **Duplicate and unreadable proxies:** the config editor marks them (`ConfigProblems.of` in
  `config_document.dart`): a duplicate has every field but `tag` the same, key order ignored; an unreadable
  one has no `type`, is not a JSON object, or has a type the schema does not have. The editor deletes
  none of them, but the core leaves out a repeat with the same name when the profile is saved. The filter leaves
  duplicates under any name and insecure ones out, and that holds after every update.
- **The protocol picker** offers every outbound and endpoint type in
  `assets/config_editor/config_schema.json` (made by `make config-editor-assets` from
  hiddify-sing-box's `docs/schema.json`), except `hiddenProtocols` (Tor, which the core
  refuses as it runs a program of the device, groups and server-side endpoints). The picker groups types by `protocolCatalog`, and the wizard asks for the fields in
  `essentialFields`. A type only works if the core is built with its tag in hiddify-core's
  `Makefile` (e.g. `with_ikev2` for `ikev2-client`).
- **Fields that reach into the device** (`reachesDevice`: `certificate_path`, `netns`, ...) are taken out of every
  profile by the core, which says it only in its log. The editor does not offer them, and a toast names them when a config
  that has some is added, opened or edited as JSON (`deviceFieldsOf`).
- **SSTP:** `sstp-client` (Microsoft SSTP VPN over TLS, `with_sstp`) is a core endpoint like `ikev2-client`: the
  core imports an `sstp://user:pass@host:port?sni=&insecure=1&auth=mschapv2&mppe=1#name` link, and the app only
  lists it (`protocolCatalog` leaves it in "other", `essentialFields` asks for username, password, host and TLS,
  `sstp-server` is hidden). The picker shows it once `assets/config_editor/config_schema.json` is regenerated.
- **OpenConnect (AnyConnect):** `openconnect` (Cisco AnyConnect, ocserv, GlobalProtect, Fortinet, F5, Pulse, Juniper;
  `with_openconnect`) is a core endpoint too. The core imports an `openconnect://user:pass@host:port?flavor=&group=&sni=&insecure=1#name`
  link, with `secret=` for an ocserv in camouflage (`camouflage_secret`, sent only to that server) and `bmtu=` for the MTU of the network
  under it (`base_mtu`). Its errors are in the words of OpenVPN's, so `OvpnPrompt` asks for the user name and password, or for trust; the fingerprint is of the
  certificate's **public key** (`TrustCertificateDialog.publicKey`), pinned as `tls.peer_fingerprint: "sha256:<hex>"`. What the server asks
  beyond these (a one-time code, a group) is a form its login waits with, `OutboundInfo.authChallenge`: `OvpnPrompt` shows it
  (`OvpnAnswerNeed`, `AuthChallengeDialog`) and gives the answer to that same login (`HiddifyCoreService.answerAuthChallenge`).
  Nothing of it is saved and nothing reconnects, as a code works once; a wrong code comes back as a form with another id, which
  is asked for again. A field may be left empty: the server says when it wants more. OpenVPN's challenges come the same way. A VPN
  that a proxy goes through is in no group: the main list has it in `detours`, which `OvpnPrompt` reads too.
  A sign-in on a web page (single sign-on, SAML) comes as `authChallenge.browser`: `BrowserSignInDialog` (`lib/features/profile/sso/`) shows the
  page, `SignInWatch` tells when it has what the server waits for (cookies, response headers or a callback address), and the result goes to the same
  login. Android, iOS and macOS show it in the app (`webview_flutter`); Windows and Linux in a window of an installed Chrome, Edge or Chromium with an
  empty profile of its own, deleted after it (`ChromiumSignIn`, over the DevTools protocol). Which page is
  open is asked each time the cookies are read, as Chrome does not always tell a navigation. The page goes through the core's
  `SignInProxy`, as the connection itself waits for the sign-in; a web view takes that proxy from iOS 17 and macOS 14 on, so
  in VPN mode the page does not load on older ones, and the dialog says so (`oldSystemHint`). A snap has its own `/tmp`, so the
  snap of Chromium gets its profile in `~/snap/chromium/common` (`ChromiumSignIn.profileParent`). On Android read cookies with `sign_in_cookies`: the plugin's `getCookies` cuts a value at its last `=`.
- **Security step of the wizard:** only for a type whose `tls` has an `enabled` field. OpenVPN, OpenConnect and MASQUE are always in
  TLS of their own, and the core refuses `enabled` or `utls` there.
- **IKEv2 links:** the core imports a `zedsecure://` link (the ZedSecure app's: base64url JSON with a name and one
  server) of kind `ikev2` as an `ikev2-client`. Its other kinds, a secret encrypted for that app (`zsx:`) and a
  certificate that is only in a phone's key store are refused with the reason.

## Rules and pitfalls

- The app never parses proxy links. A profile that fails to import is a hiddify-core question
  (`Parse`), unless the download itself failed.
- The core has one set of options, which a parse, a start and a reload each read as they are asked for: the
  options and the call that reads them go together, one pair at a time (`HiddifyCoreService._inOptionsOrder`).
- A download can take a minute: an update saves only what it brought, never the name or the override as they
  were before it (`_keepingChanges`). Adding a link that is a profile already changes its name and update
  interval, and keeps the rest of the override (`_withGiven`). Saving a profile's page is no update:
  `lastUpdate` of a subscription stays.
- A profile's page may be open while the profile is changed elsewhere (extra security from the home screen
  widget): `offlineUpdate` gets the profile as it was `opened`, and saves only the fields of the override that
  the user changed since (`UserOverride.withEdits`).
- `getByUrl` matches the whole link, in any letter case: a link that is part of another profile's link is
  another profile. An update of a known profile goes by its id, never by its link.
- The update interval is in hours in `UserOverride`, and in seconds in the database column.
- A profile override is allowed only for the keys in `ProfileParser.allowedOverrideConfigs`;
  it is merged into the settings by `ConfigOptionRepository.fullOptionsOverrided`
  ([settings.md](settings.md)).
- The schema and its migrations: [lib/core/db/README.md](../lib/core/db/README.md).
