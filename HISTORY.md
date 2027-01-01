# Changelog


## 6.5.0 (2027-01-01)

#### New

* A person's traffic is the same number in every mode.
* Links stay good in every mode, a prompt for a taken port, SOCKS only after a warning.
* Internal panel to share the connection with people.
* Share a profile or a proxy as share links.
* Udphop mode packetLocal, a new local port every few packets.
* Add Anonymous WARP free profile.
* Fakehost2 mask, retry MASQUE after a refused handshake.

#### Fix

* Update a subscription behind a DNS that gives a filter's address.
* Look a subscription's server up with an encrypted DNS when the device's finds nothing.
* Make the Russian panel hints clearer.
* Counts from before a reset stay away, no keys in backups, the local port without shared SOCKS.
* An HTTP proxy link with a mask is a proxy.
* End the false positives of Kaspersky and AhnLab.
* Warn when a server's key changed, keep its passwords out of backups.
* Share a proxy with the one its handshake goes through.
* Let a phone sleep, and take less memory for long lists.
* Explain a server Psiphon can't reach, and resolve the scanner's names directly.
* Tidy the counts and filter chips of the keep top card.
* Stop the proxy engine when Windows ends the session.
* Put the port of a searched address in the port field.

#### Other

* Record hiddify-core release 6.5.0.
* Update hiddify-core.
* Bump hiddify-core.
* Update hiddify-core.
* Update hiddify-core.
* Update hiddify-core.
* Bump hiddify-core.
* Wait for the second connect, however busy the machine is.
* Update hiddify-core.
* Bump hiddify-core.
* Bump hiddify-core.
* Bump hiddify-core.
* Bump hiddify-core.
* Bump hiddify-core.
* Bump hiddify-core.
* Bump hiddify-core.

## 6.4.0 (2026-12-31)

#### New

* Xray-core 26.12.31, Hysteria2 obfs webrtc, tsudoku mask.
* Port the anti-filter work of GFW-knocker's Xray-core.

#### Other

* Record hiddify-core release 6.4.0.
* Bump hiddify-core.
* Wait for the bot's link, however long rpm takes.

## 6.3.0 (2026-12-31)

#### New

* Ghost and tcp-reset masks, read GFW-knocker's sniSpoof and tcpReset.
* SNI spoof on iOS.
* Choose the Cloudflare data centers the WARP scan uses.
* List a proxy's errors in its details, field by field.
* Cut the ClientHello only up to the server name.
* A DNS server for a rule, and a switch to block rules without a proxy.
* Cut the ClientHello only up to the server name, with a delay limit.
* Keep the failure check's comparison to the route rules.
* Support strict proxy filters and per-rule DNS.
* Filter proxies by TLS and by server port.
* Check LinkedIn.
* OpenConnect links take the camouflage secret and the MTU.
* Limit how many working proxies run.
* Tell the connection's state by the icon's color.
* Give the unblocker and extra security their own proxy filter.
* Mark the servers whose speed was checked automatically.
* Remember working proxies across profiles, and test the speed of the untested ones.
* Mark the servers an automatic mode uses now.
* Offer to delete a subscription that no longer exists.
* Choose the profile a profile's own chain goes through.
* Sign in to a VPN server on its web page.
* Suggest the time zone of the exit.
* Read links with the Decoy222 dial mode, name the configs left out.
* Encrypt a shared config for one device's public key.
* Ask for the one-time code of an OpenConnect server.
* Offer "Start at login" in router mode, and fix it for the AppImage.
* Choose extra security or the unblocker for each profile.
* Say when the kill switch stops local network sharing on Linux.
* Check Amazon Web Services.
* Test a route by site, IP, app, port and network, also before connecting.
* Filter for proxies with their exit in the server's country.
* Check Perplexity.
* Make OpenConnect (AnyConnect) usable from the app.
* Block the traffic no rule matches, and open the route test from Routing.
* Offer a report when iOS closed the VPN for its memory.
* Set up an Aether proxy by hand, like the other protocols.
* Import zedsecure:// IKEv2 links and ssh://user,password,@host.
* Turn off the QUIC connection ID of WARP over MASQUE.
* Add an option to use only the user's remote DNS.
* Check Telegram.
* Choose a routing rule's proxies from a searchable list.
* Set keep top and every filter in one dialog.
* Custom path and a server without TLS, for use behind an HTTPS proxy.
* Let combine internet connections be added to the quick settings.
* A running app notices a new release, betas within hours.
* Betas of a version, v6.3.0.b1, that TestFlight takes as builds of it.

#### Fix

* Keep what is no app list out of the log.
* Correct the findings of a code review of v6.2.2.b8.
* Hold the core to a memory limit that fits the device.
* Show the connection's state on a pinned taskbar button.
* Refuse what is no options file, and keep it out of the log.
* Show the status colors on the taskbar button.
* Validate routing policy before importing options.
* Put a searched IP address in the route test's IP field.
* Leave out the proxies a subscription repeats.
* Write the time into the lines of the core's log file.
* Close the dialed socket on cancellation.
* Keep concurrent profile builds independent.
* Translate the LinkedIn check in the other 26 languages.
* Fill the missing translations of all languages.
* What the second release review of v6.2.1..main found.
* Close the notification on screen when a menu opens.
* Read repeated and blank subscription headers.
* Keep the link's token out of the profile name.
* Do not log a closed connection to the core as an error.
* Ask for the password of a locked subscription.
* Keep the end of long pages above the system navigation bar.
* Connect with Hiddify Manager's XHTTP links when its mux is on.
* End the speed check when the device sleeps.
* Show the card's text in regular weight and a smaller size.
* Stop IP lookups when the device sleeps.
* Handle state changes during ticker registration.
* Do not stop videos with the speed check, nor stay on a slow server.
* Carry Telegram and sites through Soar on filtered networks.
* Smooth the small text on Windows, and show sizes in GB.
* Test no servers for a network change while the device sleeps.
* Import XHTTP links that name the REALITY key "password".
* Start the core from the last request in an On-Demand start.
* Give Flutter an OpenGL ES context again on Wayland.
* Keep tickers stopped until both device and network wake.
* Keep On-Demand when cleanup finds a disconnected tunnel.
* Mark the servers in use with a blinking dot, not a border.
* Keep a start and a stop quick with thousands of proxies.
* See the end of a VPN's web sign-in when Chrome does not tell it.
* Save a stop at once also while the app itself disconnects.
* No crash on quit on Linux, and a hidden start stays hidden.
* Make the Russian speed check and port texts clearer.
* What the release review of v6.2.1..main found.
* Finish and save a stop before the phone can end the app.
* Tell the state of the core that runs the tunnel.
* The window goes at once when the app is closed.
* Share the right proxy of a chain's profile after its update.
* Add a profile for each of several links, whichever way they come.
* Keep dialogs and pages open when the phone is rotated.
* Read pasted subscription links however they are spaced.
* Read a locked shared profile again after its disguise.
* Drag only the card when reordering profiles.
* Share and edit the right proxy after a profile update.
* Stop the battery drain of a nearly full VPN and idle WARP.
* Test servers every interval, not every other one.
* The Unblocker no longer shows as failed after one lost ping.
* Put the logo and the app's name on one line.
* Connect again after an internet outage, and do not freeze during it.
* Open a VPN's sign-in page in Chrome and Chromium on Linux.
* Uploads no longer fill the memory of an iOS VPN.
* Show the picked buttons on the 4x2 home widget.
* Open sites through Soar and other DNS tunnels.
* Accept subscription-userinfo without total or expire.
* Install the Debian package from the app on Linux.
* Offer another port when the local proxy's cannot be opened.
* Do not mix up upload and download in Persian.
* Always ask about an import link on the desktop.
* Leave a server that loses a part of its connections.
* Do not start another program's AppImage at login.
* Connect again only after the new mode is saved.
* Ask for the code of a VPN that the proxy goes through, and take empty fields.
* Keep filtered proxies out of auto, resume an update after permission.
* Keep a request's trace out of the connections dialled for it.
* A number in the JSON editor stays one.
* A disconnect lets the traffic out also after a stop of the app's own.
* A disconnect ends a connect that waits for its turn.
* Always-on stops when asked and connects on any network, and no freezes on status.
* The kill switch stays closed while the app reconnects, and the VPN returns after a reboot.
* Secrets and sites stay out of logs and Sentry, and links of other clients import again.
* Nothing the user chose is lost by an update, a link added again or the editor.
* One change at a time, the newest wins, and options travel with their config.
* One silent IP service no longer ends the IP lookup.
* Ask for VPN credentials when a config is added from a link.
* Keep a trusted certificate that was renewed, or whose server list changed.
* A disconnect during a reconnect ends it, with no error.
* A start that ends late does not touch the connection made after it.
* Switching to a profile that is gone says so, and does not wait forever.
* A trusted certificate stays with its server.
* Only a subscription its server says is gone is given up, not one that is down.
* Disconnecting or quitting after a failure does not leave the computer offline.
* Judge a server by its test, not by failed connections.
* Make the Russian Perplexity check text clearer.
* Restore more settings on import, open the logs without a freeze.
* Keep the widget's state, ping and server current with the app closed.
* Say when "Choose proxies" is of a profile that is not active.
* A deleted subscription that is the only one is no longer asked for forever.
* An OpenConnect server the user trusts stays trusted after an update.
* The app's own stops keep the firewall on macOS too, and after a failed core.
* Write the ping in the language's own order, and fit the kill switch card's text.
* Search again when the Unblocker's tunnel is lost.
* Share the VPN on the local network in VPN mode.
* Unknown when Google places the address where the app is not offered.
* One bad link no longer fails a subscription, and all are listed.
* Keep the kill switch when the app gives up on a VPN start.
* Leave out only the Clash and Xray servers that can not be read.
* Connect when the download server is a name and the main one an IP.
* Say that another VPN is active when it holds the TUN address.
* Stop flags sitting above the text on Windows.
* Translate Android's own texts to Russian and Persian.
* Apply the chosen fragment packets, and fragment TLS on plain TCP.
* A slow or restarting Tor does not end the service.
* Keep a ticked protocol that has no transport of its own.
* Test what failed while WARP was away once it connects again.
* Give the list of the "Choose proxies" dialog room on a phone.
* Read uTLS fingerprint names in any case.
* A reload while the service starts does not end it.
* What the release review's fixes on main still lacked.
* AnyTLS without an ALPN offers h2, http/1.1 and h3.
* Problems found by the OS lab test of v5.9.15..main.
* Problems found in the release review of v5.9.15 to 6.2.2.b1.
* Start the portable app without the Visual C++ runtime installed.
* Add the missing Russian translations.
* Reset the VPN profile also when the core does not answer.
* Ask once for the VPN permission, and say in the user's language that it is missing.
* Ask the system resolver when no other direct DNS server answers.
* End the process without library destructors on quit.
* Keep the selected proxy when the service mode changes.
* Keep a VPN whose service is slow to say where the system proxy goes.
* Test the servers behind a chain hop a few at a time.
* Let auto_redirect traffic through the Linux firewall.
* Tell why the VPN did not start, and finish a profile reset before connecting.
* Show a run the device closed only with the kill switch on.
* Complete the Simplified Chinese localization.
* Add the missing Russian WARP text and capitalize "Ваш".
* Each beta has its own build number, so its end by an update is no crash.
* The editor reads name patterns as the core does.
* Only answer the update checks started there.
* Close the core when a start by the system fails.
* Rules for apps match on Android 7 to 9.
* Use the real network when another VPN is connected, and wait for a new one to be ready.
* Paused apps no longer stop the other downloads, and many transfers no longer end the VPN.
* Keep a right password and show a working tunnel as available.
* Leave a WARP connection as soon as it has ended.
* Measure one server at a time, or as many as the user chooses.
* Leave a WARP connection that stops carrying data.
* Connect with a subscription too large for the VPN profile.
* Go to the next server when one fails, and leave one that keeps failing.
* Connect through a Psiphon handshake and keep a link's port.
* Show NotebookLM by its new name in the service check.
* Test a WARP endpoint as soon as it connects.
* Keep the address and port of a WARP link.
* No crash when a connection is lost during an upload.
* Say how to keep the VPN on when the device closed the app.
* Show a tap on the widget's Hi button at once.
* Start the VPN with the kill switch and the System or Mixed stack.
* Share the first scan and probe few endpoints at once.
* Keep the widget's tap until a slow tunnel answers.
* Make the home widget's taps, server and profile list reliable.
* REALITY fingerprint order and fewer parallel proxy connections.
* Show which proxies the filter leaves out.
* Connect with the first handshake, not after 10 seconds.
* Look at the path before asking for the password.
* An app update is no crash, and Telegram starts the bot first.
* Connect in the work profile while the personal one is connected.
* Stop flags sitting below the text on iOS and macOS.
* Ask as other clients when a subscription has few or no servers.
* Read all of a Hysteria2 server in Xray JSON configs and links.
* Give the proxy search the whole profile page.
* Make the JSON editor's header and search readable.
* Translate the config editor into Persian.
* Never offer the old version's end as a crash after an update.
* Keep the system DNS on the TUN's own address on macOS.

#### Other

* Record hiddify-core release 6.3.0.
* Update hiddify-core.
* Update hiddify-core.
* Bump hiddify-core.
* Bump softprops/action-gh-release from 3.1.0 to 3.1.1.
* Update hiddify-core.
* Update hiddify-core.
* Update hiddify-core.
* Bump hiddify-core.
* Update hiddify-core.
* Bump hiddify-core.
* CoreState is not the tunnel's on iOS either.
* Bump hiddify-core.
* Bump FilterNet to v3.0.2.
* Update VayDNS to v0.4.0.
* Bump FilterNet to v3.0.1.
* Bump hiddify-core.
* Start the second choice once the first waits for the connection.
* Bump hiddify-core.
* Bump hiddify-core.
* Wait for the installer instead of a number of pumps.
* Update hiddify-core.
* Bump hiddify-core.
* Use an example address.
* Bump hiddify-core.
* Merge GitHub's main into hiddify-core.
* Update hiddify-core.
* Bump hiddify-core.
* Remove the device key, one key encrypts configs.
* Bump FilterNet to v2.6.0.
* Update hiddify-core.
* Update hiddify-core.
* Update hiddify-core.
* Bump hiddify-core.
* Bump hiddify-core.
* Bump hiddify-core.
* Update hiddify-core.
* Bump hiddify-core.
* A short outage of Sentry does not fail a release build.
* Bump hiddify-core.
* Update hiddify-core.
* Bump hiddify-core.
* Bump hiddify-core for the submodules it pins.
* Hiddify-core with the macOS build fixed.
* Hiddify-core with fixes for crash reports, KCP servers and WARP.
* Hiddify-core with less memory for KCP.
* Hiddify-core with WARP over WireGuard on filtered lines, less memory for gRPC, and fixes with Xray.
* Hiddify-core with fixes for iOS uploads and memory, Smux, WARP and DNS tunnels.
* Hiddify-core with sing-box 1.15.0-beta.6, WARP on filtered lines and BBR.
* Bump FilterNet to v2.5.1.
* Update hiddify-core.
* Hiddify-core with less memory on iOS, faster uploads and AmneziaWG servers.
* When a hot reload is a restart on iOS.
* Update hiddify-core.
* Hiddify-core with dynbuf v0.1.1 and the smux fix.
* A beta's MSIX has its own version, so it updates the one before.
* Hiddify-core with the fixes of the review since v6.2.1.
* Hiddify-core with the fork sync.
* The config editor's schema of the new core.
* Bump actions/checkout to v7 and action-gh-release to v3.1.0.
* Update hiddify-core.
* Bump hiddify-core for iOS speed, XDRIVE, Mux.Cool and MASQUE.
* Update hiddify-core.
* Update hiddify-core.
* Update hiddify-core.
* Update hiddify-core.
* Update hiddify-core.
* Update hiddify-core.

## 6.2.2.b9 (2026-12-31)

#### New

* Choose the Cloudflare data centers the WARP scan uses.
* List a proxy's errors in its details, field by field.
* Cut the ClientHello only up to the server name.
* A DNS server for a rule, and a switch to block rules without a proxy.
* Cut the ClientHello only up to the server name, with a delay limit.
* Keep the failure check's comparison to the route rules.
* Support strict proxy filters and per-rule DNS.
* Filter proxies by TLS and by server port.
* Check LinkedIn.
* OpenConnect links take the camouflage secret and the MTU.
* Limit how many working proxies run.
* Tell the connection's state by the icon's color.
* Give the unblocker and extra security their own proxy filter.
* Mark the servers whose speed was checked automatically.
* Remember working proxies across profiles, and test the speed of the untested ones.
* Mark the servers an automatic mode uses now.
* Offer to delete a subscription that no longer exists.
* Choose the profile a profile's own chain goes through.
* Sign in to a VPN server on its web page.
* Suggest the time zone of the exit.
* Read links with the Decoy222 dial mode, name the configs left out.
* Encrypt a shared config for one device's public key.
* Ask for the one-time code of an OpenConnect server.
* Offer "Start at login" in router mode, and fix it for the AppImage.
* Choose extra security or the unblocker for each profile.
* Say when the kill switch stops local network sharing on Linux.
* Check Amazon Web Services.
* Test a route by site, IP, app, port and network, also before connecting.
* Filter for proxies with their exit in the server's country.
* Check Perplexity.
* Make OpenConnect (AnyConnect) usable from the app.
* Block the traffic no rule matches, and open the route test from Routing.
* Offer a report when iOS closed the VPN for its memory.
* Set up an Aether proxy by hand, like the other protocols.
* Import zedsecure:// IKEv2 links and ssh://user,password,@host.
* Turn off the QUIC connection ID of WARP over MASQUE.
* Add an option to use only the user's remote DNS.
* Check Telegram.
* Choose a routing rule's proxies from a searchable list.
* Set keep top and every filter in one dialog.
* Custom path and a server without TLS, for use behind an HTTPS proxy.
* Let combine internet connections be added to the quick settings.
* A running app notices a new release, betas within hours.
* Betas of a version, v6.3.0.b1, that TestFlight takes as builds of it.

#### Fix

* Show the connection's state on a pinned taskbar button.
* Refuse what is no options file, and keep it out of the log.
* Show the status colors on the taskbar button.
* Validate routing policy before importing options.
* Put a searched IP address in the route test's IP field.
* Leave out the proxies a subscription repeats.
* Write the time into the lines of the core's log file.
* Close the dialed socket on cancellation.
* Keep concurrent profile builds independent.
* Translate the LinkedIn check in the other 26 languages.
* Fill the missing translations of all languages.
* What the second release review of v6.2.1..main found.
* Close the notification on screen when a menu opens.
* Read repeated and blank subscription headers.
* Keep the link's token out of the profile name.
* Do not log a closed connection to the core as an error.
* Ask for the password of a locked subscription.
* Keep the end of long pages above the system navigation bar.
* Connect with Hiddify Manager's XHTTP links when its mux is on.
* End the speed check when the device sleeps.
* Show the card's text in regular weight and a smaller size.
* Stop IP lookups when the device sleeps.
* Handle state changes during ticker registration.
* Do not stop videos with the speed check, nor stay on a slow server.
* Carry Telegram and sites through Soar on filtered networks.
* Smooth the small text on Windows, and show sizes in GB.
* Test no servers for a network change while the device sleeps.
* Import XHTTP links that name the REALITY key "password".
* Start the core from the last request in an On-Demand start.
* Give Flutter an OpenGL ES context again on Wayland.
* Keep tickers stopped until both device and network wake.
* Keep On-Demand when cleanup finds a disconnected tunnel.
* Mark the servers in use with a blinking dot, not a border.
* Keep a start and a stop quick with thousands of proxies.
* See the end of a VPN's web sign-in when Chrome does not tell it.
* Save a stop at once also while the app itself disconnects.
* No crash on quit on Linux, and a hidden start stays hidden.
* Make the Russian speed check and port texts clearer.
* What the release review of v6.2.1..main found.
* Finish and save a stop before the phone can end the app.
* Tell the state of the core that runs the tunnel.
* The window goes at once when the app is closed.
* Share the right proxy of a chain's profile after its update.
* Add a profile for each of several links, whichever way they come.
* Keep dialogs and pages open when the phone is rotated.
* Read pasted subscription links however they are spaced.
* Read a locked shared profile again after its disguise.
* Drag only the card when reordering profiles.
* Share and edit the right proxy after a profile update.
* Stop the battery drain of a nearly full VPN and idle WARP.
* Test servers every interval, not every other one.
* The Unblocker no longer shows as failed after one lost ping.
* Put the logo and the app's name on one line.
* Connect again after an internet outage, and do not freeze during it.
* Open a VPN's sign-in page in Chrome and Chromium on Linux.
* Uploads no longer fill the memory of an iOS VPN.
* Show the picked buttons on the 4x2 home widget.
* Open sites through Soar and other DNS tunnels.
* Accept subscription-userinfo without total or expire.
* Install the Debian package from the app on Linux.
* Offer another port when the local proxy's cannot be opened.
* Do not mix up upload and download in Persian.
* Always ask about an import link on the desktop.
* Leave a server that loses a part of its connections.
* Do not start another program's AppImage at login.
* Connect again only after the new mode is saved.
* Ask for the code of a VPN that the proxy goes through, and take empty fields.
* Keep filtered proxies out of auto, resume an update after permission.
* Keep a request's trace out of the connections dialled for it.
* A number in the JSON editor stays one.
* A disconnect lets the traffic out also after a stop of the app's own.
* A disconnect ends a connect that waits for its turn.
* Always-on stops when asked and connects on any network, and no freezes on status.
* The kill switch stays closed while the app reconnects, and the VPN returns after a reboot.
* Secrets and sites stay out of logs and Sentry, and links of other clients import again.
* Nothing the user chose is lost by an update, a link added again or the editor.
* One change at a time, the newest wins, and options travel with their config.
* One silent IP service no longer ends the IP lookup.
* Ask for VPN credentials when a config is added from a link.
* Keep a trusted certificate that was renewed, or whose server list changed.
* A disconnect during a reconnect ends it, with no error.
* A start that ends late does not touch the connection made after it.
* Switching to a profile that is gone says so, and does not wait forever.
* A trusted certificate stays with its server.
* Only a subscription its server says is gone is given up, not one that is down.
* Disconnecting or quitting after a failure does not leave the computer offline.
* Judge a server by its test, not by failed connections.
* Make the Russian Perplexity check text clearer.
* Restore more settings on import, open the logs without a freeze.
* Keep the widget's state, ping and server current with the app closed.
* Say when "Choose proxies" is of a profile that is not active.
* A deleted subscription that is the only one is no longer asked for forever.
* An OpenConnect server the user trusts stays trusted after an update.
* The app's own stops keep the firewall on macOS too, and after a failed core.
* Write the ping in the language's own order, and fit the kill switch card's text.
* Search again when the Unblocker's tunnel is lost.
* Share the VPN on the local network in VPN mode.
* Unknown when Google places the address where the app is not offered.
* One bad link no longer fails a subscription, and all are listed.
* Keep the kill switch when the app gives up on a VPN start.
* Leave out only the Clash and Xray servers that can not be read.
* Connect when the download server is a name and the main one an IP.
* Say that another VPN is active when it holds the TUN address.
* Stop flags sitting above the text on Windows.
* Translate Android's own texts to Russian and Persian.
* Apply the chosen fragment packets, and fragment TLS on plain TCP.
* A slow or restarting Tor does not end the service.
* Keep a ticked protocol that has no transport of its own.
* Test what failed while WARP was away once it connects again.
* Give the list of the "Choose proxies" dialog room on a phone.
* Read uTLS fingerprint names in any case.
* A reload while the service starts does not end it.
* What the release review's fixes on main still lacked.
* AnyTLS without an ALPN offers h2, http/1.1 and h3.
* Problems found by the OS lab test of v5.9.15..main.
* Problems found in the release review of v5.9.15 to 6.2.2.b1.
* Start the portable app without the Visual C++ runtime installed.
* Add the missing Russian translations.
* Reset the VPN profile also when the core does not answer.
* Ask once for the VPN permission, and say in the user's language that it is missing.
* Ask the system resolver when no other direct DNS server answers.
* End the process without library destructors on quit.
* Keep the selected proxy when the service mode changes.
* Keep a VPN whose service is slow to say where the system proxy goes.
* Test the servers behind a chain hop a few at a time.
* Let auto_redirect traffic through the Linux firewall.
* Tell why the VPN did not start, and finish a profile reset before connecting.
* Show a run the device closed only with the kill switch on.
* Complete the Simplified Chinese localization.
* Add the missing Russian WARP text and capitalize "Ваш".
* Each beta has its own build number, so its end by an update is no crash.
* The editor reads name patterns as the core does.
* Only answer the update checks started there.
* Close the core when a start by the system fails.
* Rules for apps match on Android 7 to 9.
* Use the real network when another VPN is connected, and wait for a new one to be ready.
* Paused apps no longer stop the other downloads, and many transfers no longer end the VPN.
* Keep a right password and show a working tunnel as available.
* Leave a WARP connection as soon as it has ended.
* Measure one server at a time, or as many as the user chooses.
* Leave a WARP connection that stops carrying data.
* Connect with a subscription too large for the VPN profile.
* Go to the next server when one fails, and leave one that keeps failing.
* Connect through a Psiphon handshake and keep a link's port.
* Show NotebookLM by its new name in the service check.
* Test a WARP endpoint as soon as it connects.
* Keep the address and port of a WARP link.
* No crash when a connection is lost during an upload.
* Say how to keep the VPN on when the device closed the app.
* Show a tap on the widget's Hi button at once.
* Start the VPN with the kill switch and the System or Mixed stack.
* Share the first scan and probe few endpoints at once.
* Keep the widget's tap until a slow tunnel answers.
* Make the home widget's taps, server and profile list reliable.
* REALITY fingerprint order and fewer parallel proxy connections.
* Show which proxies the filter leaves out.
* Connect with the first handshake, not after 10 seconds.
* Look at the path before asking for the password.
* An app update is no crash, and Telegram starts the bot first.
* Connect in the work profile while the personal one is connected.
* Stop flags sitting below the text on iOS and macOS.
* Ask as other clients when a subscription has few or no servers.
* Read all of a Hysteria2 server in Xray JSON configs and links.
* Give the proxy search the whole profile page.
* Make the JSON editor's header and search readable.
* Translate the config editor into Persian.
* Never offer the old version's end as a crash after an update.
* Keep the system DNS on the TUN's own address on macOS.

#### Other

* Update hiddify-core.
* Bump hiddify-core.
* Bump softprops/action-gh-release from 3.1.0 to 3.1.1.
* Update hiddify-core.
* Update hiddify-core.
* Update hiddify-core.
* Bump hiddify-core.
* Update hiddify-core.
* Bump hiddify-core.
* CoreState is not the tunnel's on iOS either.
* Bump hiddify-core.
* Bump FilterNet to v3.0.2.
* Update VayDNS to v0.4.0.
* Bump FilterNet to v3.0.1.
* Bump hiddify-core.
* Start the second choice once the first waits for the connection.
* Bump hiddify-core.
* Bump hiddify-core.
* Wait for the installer instead of a number of pumps.
* Update hiddify-core.
* Bump hiddify-core.
* Use an example address.
* Bump hiddify-core.
* Merge GitHub's main into hiddify-core.
* Update hiddify-core.
* Bump hiddify-core.
* Remove the device key, one key encrypts configs.
* Bump FilterNet to v2.6.0.
* Update hiddify-core.
* Update hiddify-core.
* Update hiddify-core.
* Bump hiddify-core.
* Bump hiddify-core.
* Bump hiddify-core.
* Update hiddify-core.
* Bump hiddify-core.
* A short outage of Sentry does not fail a release build.
* Bump hiddify-core.
* Update hiddify-core.
* Bump hiddify-core.
* Bump hiddify-core for the submodules it pins.
* Hiddify-core with the macOS build fixed.
* Hiddify-core with fixes for crash reports, KCP servers and WARP.
* Hiddify-core with less memory for KCP.
* Hiddify-core with WARP over WireGuard on filtered lines, less memory for gRPC, and fixes with Xray.
* Hiddify-core with fixes for iOS uploads and memory, Smux, WARP and DNS tunnels.
* Hiddify-core with sing-box 1.15.0-beta.6, WARP on filtered lines and BBR.
* Bump FilterNet to v2.5.1.
* Update hiddify-core.
* Hiddify-core with less memory on iOS, faster uploads and AmneziaWG servers.
* When a hot reload is a restart on iOS.
* Update hiddify-core.
* Hiddify-core with dynbuf v0.1.1 and the smux fix.
* A beta's MSIX has its own version, so it updates the one before.
* Hiddify-core with the fixes of the review since v6.2.1.
* Hiddify-core with the fork sync.
* The config editor's schema of the new core.
* Bump actions/checkout to v7 and action-gh-release to v3.1.0.
* Update hiddify-core.
* Bump hiddify-core for iOS speed, XDRIVE, Mux.Cool and MASQUE.
* Update hiddify-core.
* Update hiddify-core.
* Update hiddify-core.
* Update hiddify-core.
* Update hiddify-core.
* Update hiddify-core.

## 6.2.1 (2026-12-22)

#### New

* Tell when IP forwarding in Windows blocks the VPN, and turn it off.
* Combine the device's internet connections.
* Run the connection in the app process in the simulator.
* Correct a wrong device clock without holding up the start.
* Optionally send Apple push notifications through the VPN.
* Check Discord.
* Bring the home widget up to the Android widget.
* Run the home widget's taps without the app, in four sizes.
* Explain include/remove mode in the profile filter.
* Choose where the traffic no rule matches goes.
* Make the name optional when adding a subscription by hand.
* Show a loading page until the app is on screen.
* The browser app runs on the core that serves it.
* Add share button and open the report in a browser on iOS and macOS.
* Add a WARP -> Psiphon chain to the free WARP profile.
* One filter for the proxies page, applied by keep top.
* Share one proxy from the config editor.
* FilterNet 2.4.0 and any region code.
* Include or exclude a subscription's proxies by name, protocol and country.
* Add the profile filter strings.
* Add Psiphon (Multi-CDN) free profile.
* Mark and filter insecure, invalid and duplicate proxies.
* Sync Russian locale with English (from #2948 by @Hollicsh).
* Link the commits to GitHub and show the app commit's date.
* Show the app's commit and the core's version and commit.
* Show tap-to-switch tip with 2+ profiles.
* Add the "Highest speed" goal that ranks servers by real transfer speed.
* Option to keep the same Psiphon exit IP after a reconnect.
* Filter the proxies list by ping and protocol.
* Upgrade hiddify-sing-box to sing-box 4047513ce96b and add the SSTP client.
* Add fake-ttl SNI spoof that needs no root.
* Show the service mode on the connected tray icon.
* Block or bypass TUN connections with no owning app.
* Use another subscription as the Extra Security / Unblocker hop.
* Add an Advanced menu with the FilterNet report.
* Show the exit flag with the server's in a bubble by default.
* Update macOS deployment target to 13.0 and improve emoji font handling.
* Ask what to do when an added profile already exists.
* Send a link to a computer on the local network, not only to a TV.
* Ping a green proxy at once when its connections fail.
* Richer tray menu, global hotkeys, command line control and LAN sharing guard.
* Mark serverless-only profiles with a small label.
* Add several files at once, and open .ovpn/.conf/.zip with Hiddify.
* Build with Tailscale again and route the tailnet to its endpoint.
* Offer the IKEv2 client in the config editor.
* Live connections page and a route test.
* Add an http(s) link that can not be downloaded as an HTTP proxy.
* Move the app's gRPC ports off a port another program holds.
* Check what the network lets through without the VPN.
* Add Aether's modes to the free profiles.
* Show an hourglass on speed tests that wait for their turn.
* Keep Hiddify in the Dock or taskbar while hidden.
* Translate the texts for reading QR codes from the clipboard and image files.
* Read profile QR codes from the clipboard and image files.
* Read the image on the clipboard through GTK.
* English texts for reading QR codes from the clipboard and image files.
* Translate the texts for reading QR codes from the screen.
* Read profile QR codes from the screen on desktop.
* English texts for reading QR codes from the screen.
* A sing-box category, its lines at their own level.
* Option to stop keep top's test at the first working proxies.
* Add a connect toggle to Control Center.
* Show when each profile last updated; let the daily update check be turned off.
* Leak test without a setup step, profile picker on the widget's profile.
* Warn when forwarding on the egress adapter breaks the VPN.
* Add AppImage update information and .zsync.
* Add proxies to a profile from a QR code or the clipboard.
* Describe each auto select goal in the card's goal menu.
* Protocol mode, Conduit, OSL URL and beast mode in chain settings.
* Reorder profiles by hand.
* More services, TikTok without a region, reports name their service.
* Implement UnderAppStore for sing-box v1.15.0-beta.1.
* Add connect and disconnect app shortcuts.
* Select by real speed test, an upload/download check.
* A proxy rule can pick its proxies by name (proxy_filter).
* Add experimental SNI spoof to TLS tricks.
* Widget settings with a fixed size, buttons and a profile picker.
* Route Flatpak apps and AppImages on Linux.
* Download GitHub rule sets through a user GitHub proxy.
* Show the server's country beside the exit's in the proxy flag.
* Add Thai (th).
* Read the ECH parameters from a warp URI.
* Keep chosen addresses out of the TUN (route-exclude-address).
* Remember when each proxy was last picked, and sort by it.
* Opt-in custom routing that keeps the region bypass.
* Warn when the region rule or own direct rules bypass the proxy.
* Ask for subscription and OpenVPN credentials, trust OpenVPN servers once.
* Bypass Tailscale in desktop VPN mode, DoH for China's direct DNS.
* The widget shows that a tap was taken.
* The widget shows that a tap was taken.
* The widget connects and disconnects without opening the app.
* Copy the device ID from the Device info page.
* A Device info page for the user agent, device ID and config encryption key.
* Know the ShadowQUIC protocol in the proxy lists and the config editor.
* Encrypted and disguised configs: import, protected profiles, share dialog.
* The checks of ipleak.net.
* The privacy browsers in a random order, and say so.
* Run only the proxies of chosen protocols and transports.
* Services run with the leak test; privacy browsers and the danger of extensions.
* Warn when a proxy's server needs an update.
* A rejected REALITY proxy says to get the link again.
* Connect again once when the VPN service went away mid-connection.
* A Services card checks which services work through the connection.
* Check which services work through a proxy, from its info dialog.
* Resolve destination is on by default.
* Offer the core's report of a start or stop that hung.
* Know the Juicity protocol in the proxy lists and the config editor.
* An Auto redirect (nftables) switch for the Linux TUN.
* Offer any country when the chosen one has no reachable server.
* Update all subscriptions in a dialog that can go to the background.
* Let a subscription turn on block-quic, with a Block QUIC choice in the routing settings.
* Auto select by goal, on one page with the test interval.
* Show what was received when a profile can not be read.
* Adopt the UIScene life cycle.
* Send a device id (HWID) to subscription panels, and let the user agent and HWID be set.
* Keep a native crash's signal and backtrace.
* Trusted root certificates setting, Chrome's list by default.
* The kill switch through Apple's includeAllNetworks.
* The kill switch blocks traffic while connecting and after a crash.
* Its own settings page, a warning, the firewall check and removal.
* The kill switch opens the app instead of stopping.
* A kill switch that keeps the VPN and stops only on hold.
* Show whether the DNS server of the settings answers.
* Check for DNS and WebRTC leaks, with fixes for each.
* Home screen widgets for Android and iOS.
* Build a profile from proxies in the new profile sheet.
* Edit a profile's proxies in forms built from the core's schema.
* Name a VPN service that ended without stopping.
* Portable zip with an app folder and a launcher.

#### Fix

* A long value no longer freezes the app while a report is made.
* An open connection no longer holds 512 KB of memory.
* Problems found in the release review of v5.9.15 to main.
* Problems found in the release review of v5.9.15 to main.
* Close the config editor's undo messages by themselves.
* Make the home widget's taps and states reliable.
* Make the Russian IP forwarding card clearer.
* Read the subscription links that were left out, and tell about the rest.
* Keep app.log under 1 MiB while the app runs.
* Leave the connection alone when a hot reload changes nothing.
* Do not call it a crash when the device closed the app.
* Attach the last 4000 lines of each log.
* Drop the OOM draft when the core is closed.
* Stop opening every installed app's package at launch.
* Keep the VPN when its service is only slow to answer.
* Draw with OpenGL until Flutter fixes its Vulkan teardown.
* Read the exit reasons of earlier runs off the main thread.
* Stop keeping the whole proxy list alive for the tray menu.
* Hand widget taps to the running app however busy it is.
* Wait for the core's status after the widget's restart.
* Wrap the two unwrapped gRPC streams with cancelOnUnsubscribe.
* Do not start the core again on Android's restart after a crash.
* Start the core from the service again in release builds.
* Stop reconnecting by itself after the desktop VPN service is lost.
* Outline Control Center icon when off, filled when on.
* Close a late-started component only after its start stage returns.
* Ask a chain's provider terms when the widget opens the app for it.
* Ask both Netflix titles at once in the service check.
* Inset section headers and shrink the unblocker icon.
* Connect from the iOS widget's Hi button without opening the app.
* Fix cramped layouts in the service check, filter and active proxy card.
* Ask for OpenVPN credentials when a JSON config without them is added.
* Show the typed text in the config editor's proxy search.
* Ask for OpenVPN credentials of the unblocker's profile.
* Leave a proxy whose server closes every connection unanswered.
* Do not use ref after leaving the profile details page while saving.
* A send on a closed or unconnected bind is ErrClosed.
* Update Russian translation.
* Drop the disc around the kill switch icon in quick settings.
* Start endpoints without holding the manager's lock.
* Keep following the core's status when its stream is cut.
* Route the TUN's own prefix on macOS so its DNS address stays in the tunnel.
* Ask PlatformUtils, not Platform, in the client key and FilterNet code.
* Let the app compile and start in a browser.
* Pass Meta's browser check in the Meta AI service check.
* A fallback that answers while a better server's detour connects gains no point.
* Use uTLS, not Apple's TLS, for proxies behind a detour.
* The issues found in the v5.9.15..main release review.
* Hide the traffic light of the connect button in the background.
* The issues found in the v6.1.0..main release review (2).
* Keep the update dialog's buttons in one row on phones.
* Make a readable report when the core cannot be set up.
* The issues found in the v5.9.15..main release review.
* Drop the invalid chip from protocols, tidy the speed test actions.
* The issues found in the v6.1.0..main release review.
* Stack the QR above the text in the narrow "Other device" dialog.
* Map Xray packetEncoding none/packet to sing-box values.
* Name chain profile proxies by their own name and let keep top manage them.
* Keep the update notifier alive while an update runs.
* The issues found in the v5.9.15..main release review.
* Keep the proxy filter mode labels on one line on desktop.
* Keep the kill switch row's icon and text like the other rows.
* Keep a downloaded update and offer "Install" instead of a new download.
* Open the report in a browser and save it to the device on phones.
* Show the picked proxy as selected at the tap.
* Stop long options from overlapping the next chain section.
* Let the proxy filter mode labels wrap on phones.
* Give proxy packet conns a working read deadline for QUIC.
* Show speed and outbound in the notification again.
* Dial MASQUE servers at plain IPv4 through a detour.
* Keep quotes and spaces out of the fastforge recipes.
* Align the auto select rows and the proxies buttons.
* Always remove the firewall when the kill switch is turned off.
* Finish the move to the core's sing-ffi bindings.
* Align the proxies menu items and size the kill switch icon like the others.
* The issues found in the third v6.0.0..main release review.
* Use the core's sing-ffi bindings on Android, iOS and macOS.
* Start the VPN again when Android ends the app's process.
* Offer the SSTP client in the config editor.
* Fix phone spoof method, move GitHub proxy to menu, redesign proxy filter.
* The issues found in the second v6.0.0..main release review.
* Bugs found in the v6.0.0..main release review.
* Download through the running connection first, also in VPN mode.
* A group takes a NODATA answer instead of asking every other server.
* Keep Latin digits in the Persian home screen widgets.
* No cut layouts on Android; Hiddify mark in iOS Control Center.
* Report connecting until the tunnel is configured.
* Publish the session only after the connect deadline is stopped.
* Append pre-services to their own list.
* Align the kill switch quick row with the chain rows.
* Log why the control channel closed and accept lowercase cipher names.
* Preserve wakes during idle connection cleanup.
* Discard screen callbacks after tunnel stop.
* Detach the dmg's volume reliably.
* Extract the Windows Flutter SDK with tar.exe.
* Ship the C++ runtime of the compiler that built the app.
* Use one font for English and Persian so lines are spaced alike.
* Extract the Windows Flutter SDK with tar.exe.
* Failures in the main CI run.
* Install Flutter from the stable channel when the job sets CHANNEL.
* Issues found testing on the lab (consent, excluded ranges, keep top, QR, route test).
* Issues found testing the changes since 6.0.0 on the lab.
* Unlimited subscriptions on the details page; screen QR on X11.
* Issues found testing the changes since 6.0.0 on the lab.
* Pin hiddify-core again at the commit that restored dropped changes.
* Bring back submodule commits that later pins dropped.
* Match lowercased Windows WFP app IDs too.
* Keep half-close and TCP Fast Open's early write under TCP masks.
* Download everything in the core, with fallbacks; no GitHub proxy for rule sets.
* Look a node's exit IP up apart from its test.
* Name Windows 11 as 11 in reports and the issue form.
* Show the auto group and the proxy on the smallest widget.
* Tidy the proxy details dialog, device info and update pill.
* Keep direct outbounds off the unblocker hop.
* Redraw the window after it hides and shows.
* Name the auto groups in the notification as the app does.
* Never route the remote DNS servers direct.
* Start in the system's dynamic colors, without a blue flash.
* Leave the connection's slow start out of the download speed.
* Read the desktop core's setup error before it is freed.
* Draw flag emoji with the app's flag font on every platform.
* Keep the client usable after Close on a network change.
* Pause the core while the device sleeps.
* Update the tray while the window is hidden.
* Keep the options still when "Hold to stop" is toggled.
* Say why a missing profile config could not be downloaded again.
* The notification's Stop stops the VPN without opening an activity.
* Don't navigate from the error page while routes are loading.
* Offer each crash once and record why Android ended the VPN.
* Build vaydns with its kcp-go fork so small MTUs work.
* Record in the app log how the packet tunnel's runs end.
* Set the system DNS for a macOS TUN made without a Network Extension.
* Show a modded server list as ModPsiphon and keep its files apart.
* Allow StartDeepSearch on the tunnel control service.
* Read WFP results as 32-bit codes on Windows.
* Treat a subscription expire below 2001 as unknown.
* Accept only 2xx answers in URL tests.
* Keep the phone layout on a foldable.
* Restore Linux VPN service access after AppImage migration.
* Match an unclean exit to the end Android recorded before the next start.
* Stop WARP endpoints from nesting each other's registration errors.
* Don't turn on Android services direct from the old Apple rule.
* Adapt to name limits and make the smart pool carry held polls.
* Name Xray subscription proxies by their remarks.
* Refuse IPv6 before the sniff unless the proxy is verified to carry it.
* Install.sh says why it needs the administrator password.
* Install.sh installs what the app needs from the system.
* Match process names case-insensitively on Windows.
* Read <connection> blocks and drop a certificate without its key.
* The battery check does not throw without UPower.
* Router mode is offered only where the kernel has nftables.
* System proxy is offered only where the desktop can set it.
* Router mode connects without the VPN or system proxy question.
* The tray's deprecation warning is not printed.
* The software renderer runs without Impeller.
* The window icon comes from the icon theme.
* The .deb depends on the libraries the app loads.
* Let the widget's Hi button run its intent instead of opening the app.
* Show a toast when a ping test fails instead of rethrowing.
* Draw the protocols tried first by their success, CDN routes included.
* Decode the logo before the first frame so it does not pop in.
* Make one-shot core calls wait for the setup after coming back.
* Record why Android ended a run that never stopped the VPN.
* Align the kill switch icon and text with the other rows.
* The widget connects without opening an activity.
* The logo keeps its space before it is decoded (#2789).
* Leave SignPath's unsigned Windows files out of releases.
* No ABI splits when building the app bundle.
* Resolve Maven Central through Google's mirror.
* Non-final resource IDs, which R8's resource shrinking needs.
* The signed IPA check expects the widget extension too.
* Build Android again when a download failed.
* Run the Apple jobs on the xcode-27 runner label.
* Build Android with JDK 21.
* Build with Flutter 3.50.1, as the app now requires.
* The iOS release check expects the widget's provisioning profile.
* A subscription link with a host in another script is added.
* A VPN that ended with its desktop service is a lost service, not a failed start.
* Offer a start that hung on Android while it hangs, and after a stop that left it behind.
* The Toggle shortcut can be added to the home screen again.
* A stop has the core give up the start in progress.
* Name GooseRelay in the keep-top list.
* The goal button on the card in fastest too.
* Confirm a single subscription update with a toast.
* Explain the "Resolve destination" switch.
* Remove the "Automatically check connection IP" switch (#2559).
* Send shared app lists to the issues bot as a file.
* Put back the received-data hunks lost from the dialog commit.
* List Chain in Settings before the first profile is added.
* Take the macOS minimum in the release notes from the Xcode project.
* A profile the core can not read is an invalid profile, not an unexpected error.
* Auto-selection lines ending in .* cover the installed apps under that prefix.
* Ask for the store review only after a real use of a connection.
* Show a cached country that comes without an IP.
* A paused gRPC stream no longer stalls every call on the channel.
* Every log line carries its error, not only the log file's.
* Start and stop the proxy engine one at a time.
* Coming back to the app sets the core up only once the close of going away has ended.
* A network change no longer blocks the main thread in the core.
* A denied notification permission no longer blocks connecting.
* A failed core setup is the error of a profile import, not an uninitialized client.
* A report includes the VPN service the app lost.
* What was written in Report a problem is kept until it is sent.
* Register the widget observer once the service has a Context.
* Fall back to Flutter's software renderer when GTK has no OpenGL.
* Use the GTK header bar only on GNOME, so KDE Wayland gets its native title bar.
* Keep the portable build's settings in its own folder.
* Name the iOS app bundle Hiddify.app instead of Runner.app.
* Turning analytics off no longer freezes Android.
* The deep search prompt says the search took a minute.
* The network extension tells the core the app's version.
* Pasting several subscription links no longer freezes the app.
* Arrow keys leave a text field once the caret cannot move.
* The core's lowest and balance groups show in the app language.
* Reset the add retry only when loading really changes.
* Clear the newer analyzer's lints in public main's newer code.
* Clear the lint warnings of the newer analyzer.
* Compile plugins that pin compileSdk below 34 against 34.
* Startup under Riverpod 3's provider life-cycle.
* Bundle the native assets next to the exe.
* Turn off copyWith on the one-case failure unions.
* Square flags from world_flags, the lion and sun from the app.
* Keep ASCII digits readable in the config editor.

#### Other

* Record hiddify-core release 6.2.1.
* Bump hiddify-core for the encrypted profile fixes and the new app key.
* Record hiddify-core release 6.2.0.
* Bump hiddify-core and track its main branch.
* Bump hiddify-core, whose tests run in CI now.
* Remove three unused imports.
* Bump hiddify-core to 7e384f6d.
* Update hiddify-core.
* Bump hiddify-core to 70d31919.
* Bump hiddify-core to 2005f3bc.
* Bump hiddify-core to b05be84e.
* Update hiddify-core.
* Bump hiddify-core to b0a79190.
* Bump hiddify-core to c0071946.
* Bump hiddify-core to 7ca1675f.
* Bump hiddify-core to c635e737.
* Add the filter hints to the Russian locale.
* Bump hiddify-core: fuzz the subscription and profile parsers.
* Update hiddify-core.
* Bump hiddify-core: a container on 172.19.0.0/16 has IPv4.
* Bump hiddify-core to send the web build gzipped.
* Update hiddify-core.
* Sync Russian translation with English.
* Bump FilterNet to cef5088 (v2.4.1).
* Record hiddify-core release 6.1.1.
* Update hiddify-core.
* Update hiddify-core.
* Publish a self-hosted F-Droid repo from the release APKs.
* Bump hiddify-core to sing-box v1.15.0-beta.4.
* Bump hiddify-core to the merged replace forks.
* Bump hiddify-core to include the wireguard bind fix.
* Add store metadata for IzzyOnDroid.
* Record hiddify-core release 6.1.0.
* Bump hiddify-core for the clean-clone android build.
* Record hiddify-core release 6.1.2.
* Record hiddify-core at 1d769f951.
* Bump the actions group across 3 directories.
* Move to Flutter 3.50.3.
* Update Russian translation.
* Add a macOS and Windows only build.
* Fix home widget start/stale-state bugs, remove glance_widget.
* Update the Russian translation.
* Update hiddify-core.
* Bump hiddify-core to the GPL-3.0-only license.
* License the app under GPL-3.0 only.
* Update core version to 6.1.0.
* Bump hiddify-core for the macOS find level and sing-box log labels.
* Bump hiddify-core to keep every submodule commit main pinned.
* Merge remote-tracking branch 'origin/main'.
* Update hiddify-core.
* Bump hiddify-core for handshake_via=nat64 in links.
* Ignore Firebase config files.
* Update hiddify-core.
* Update hiddify-core.
* Bump hiddify-sing-box for the tailscale build fix.
* Add an agent guide and one page per feature.
* Bump hiddify-core for Aether's handshake_via and MiM NAT64.
* Bump hiddify-core for Aether's MASQUE, WARP and Psiphon ideas.
* Update hiddify-core.
* Update hiddify-core.
* Bump the actions group across 4 directories with 9 updates.
* Update hiddify-core.
* Sync the Russian translation with English.
* Ios-full makes HiddifyCore.xcframework like ios.
* A run that builds only the Google Play bundle.
* A run that builds only the Android APKs.
* Flutter 3.50.2.
* A run that builds only the iOS IPA and the Android APKs.
* Bump hiddify-core.
* Never commit a .env.
* A plain warp://auto line in the warp config.
* Move to Flutter 3.50.
* Format the Telegram channel dialog.
* Bump hiddify-core.
* Publish releases to Hiddify.App and pre-releases to Hiddify.Next.
* Remove the kill switch's firewall rule when Hiddify is uninstalled.
* Generate the config editor's schema and field docs.
* Translate the missing Simplified and Traditional Chinese keys.
* Update macOS runner version to macos-27 in workflows.
* All Linux downloads of the latest release and the one-line install command.
* Refresh pubspec.lock.
* Ambient motion reads TickerMode.getValuesNotifier.
* Send diagnostics with the Dart Sentry SDK.
* Database recovery on sqlite3 3.
* Material icons in public main's newer code.
* Move public main's newer code to Riverpod 3.
* Skip the native platform folders.
* Use Material icons and in-app SVG logos, drop three icon packages.
* Report to Sentry with the Dart SDK only.
* Drop imports that riverpod_annotation already provides.
* Replace APIs deprecated in Flutter 3.47 and drift 2.35.
* Upgrade file_picker to 10.3.10 and dynamic_color to 1.9.
* Move to Riverpod 3, freezed 4 and the analyzer 14 generators.
* Mark freezed classes abstract or sealed.
* Upgrade font_awesome_flutter to 11 and simple_icons to 16.
* Move to Gradle 9.3.1, AGP 9.1.0 and Kotlin 2.4.0.
* Upgrade sentry_flutter to 10.3.0.
* Require Flutter 3.47.9.
* The portable zip's launcher is signed by SignPath too.
* SignPath signs the portable zip's launcher.
* SignPath setup and what the release job does with it.
* Sign the Windows release with SignPath.
* Format the config value menu item.

## 6.1.1 (2026-12-20)

#### New

* Add a WARP -> Psiphon chain to the free WARP profile.
* One filter for the proxies page, applied by keep top.
* Share one proxy from the config editor.
* FilterNet 2.4.0 and any region code.
* Include or exclude a subscription's proxies by name, protocol and country.
* Add the profile filter strings.
* Add Psiphon (Multi-CDN) free profile.
* Mark and filter insecure, invalid and duplicate proxies.
* Sync Russian locale with English (from #2948 by @Hollicsh).

#### Fix

* The issues found in the v5.9.15..main release review.
* Hide the traffic light of the connect button in the background.
* The issues found in the v6.1.0..main release review (2).
* Keep the update dialog's buttons in one row on phones.
* Make a readable report when the core cannot be set up.
* The issues found in the v5.9.15..main release review.
* Drop the invalid chip from protocols, tidy the speed test actions.
* The issues found in the v6.1.0..main release review.
* Stack the QR above the text in the narrow "Other device" dialog.
* Map Xray packetEncoding none/packet to sing-box values.
* Name chain profile proxies by their own name and let keep top manage them.
* Keep the update notifier alive while an update runs.
* The issues found in the v5.9.15..main release review.
* Keep the proxy filter mode labels on one line on desktop.
* Keep the kill switch row's icon and text like the other rows.
* Keep a downloaded update and offer "Install" instead of a new download.
* Open the report in a browser and save it to the device on phones.
* Show the picked proxy as selected at the tap.
* Stop long options from overlapping the next chain section.
* Let the proxy filter mode labels wrap on phones.
* Give proxy packet conns a working read deadline for QUIC.
* Show speed and outbound in the notification again.
* Dial MASQUE servers at plain IPv4 through a detour.
* Keep quotes and spaces out of the fastforge recipes.

#### Other

* Record hiddify-core release 6.1.1.
* Update hiddify-core.
* Update hiddify-core.
* Publish a self-hosted F-Droid repo from the release APKs.
* Bump hiddify-core to sing-box v1.15.0-beta.4.
* Bump hiddify-core to the merged replace forks.
* Bump hiddify-core to include the wireguard bind fix.
* Add store metadata for IzzyOnDroid.

## 6.1.0 (2026-12-19)

#### New

* Link the commits to GitHub and show the app commit's date.
* Show the app's commit and the core's version and commit.
* Show tap-to-switch tip with 2+ profiles.
* Add the "Highest speed" goal that ranks servers by real transfer speed.
* Option to keep the same Psiphon exit IP after a reconnect.
* Filter the proxies list by ping and protocol.
* Upgrade hiddify-sing-box to sing-box 4047513ce96b and add the SSTP client.
* Add fake-ttl SNI spoof that needs no root.
* Show the service mode on the connected tray icon.
* Block or bypass TUN connections with no owning app.
* Use another subscription as the Extra Security / Unblocker hop.
* Add an Advanced menu with the FilterNet report.
* Show the exit flag with the server's in a bubble by default.
* Update macOS deployment target to 13.0 and improve emoji font handling.
* Ask what to do when an added profile already exists.
* Send a link to a computer on the local network, not only to a TV.
* Ping a green proxy at once when its connections fail.
* Richer tray menu, global hotkeys, command line control and LAN sharing guard.
* Mark serverless-only profiles with a small label.
* Add several files at once, and open .ovpn/.conf/.zip with Hiddify.
* Build with Tailscale again and route the tailnet to its endpoint.
* Offer the IKEv2 client in the config editor.
* Live connections page and a route test.
* Add an http(s) link that can not be downloaded as an HTTP proxy.
* Move the app's gRPC ports off a port another program holds.
* Check what the network lets through without the VPN.
* Add Aether's modes to the free profiles.
* Show an hourglass on speed tests that wait for their turn.
* Keep Hiddify in the Dock or taskbar while hidden.
* Translate the texts for reading QR codes from the clipboard and image files.
* Read profile QR codes from the clipboard and image files.
* Read the image on the clipboard through GTK.
* English texts for reading QR codes from the clipboard and image files.
* Translate the texts for reading QR codes from the screen.
* Read profile QR codes from the screen on desktop.
* English texts for reading QR codes from the screen.
* A sing-box category, its lines at their own level.
* Option to stop keep top's test at the first working proxies.
* Add a connect toggle to Control Center.
* Show when each profile last updated; let the daily update check be turned off.
* Leak test without a setup step, profile picker on the widget's profile.
* Warn when forwarding on the egress adapter breaks the VPN.
* Add AppImage update information and .zsync.
* Add proxies to a profile from a QR code or the clipboard.
* Describe each auto select goal in the card's goal menu.
* Protocol mode, Conduit, OSL URL and beast mode in chain settings.
* Reorder profiles by hand.
* More services, TikTok without a region, reports name their service.
* Implement UnderAppStore for sing-box v1.15.0-beta.1.
* Add connect and disconnect app shortcuts.
* Select by real speed test, an upload/download check.
* A proxy rule can pick its proxies by name (proxy_filter).
* Add experimental SNI spoof to TLS tricks.
* Widget settings with a fixed size, buttons and a profile picker.
* Route Flatpak apps and AppImages on Linux.
* Download GitHub rule sets through a user GitHub proxy.
* Show the server's country beside the exit's in the proxy flag.
* Add Thai (th).
* Read the ECH parameters from a warp URI.
* Keep chosen addresses out of the TUN (route-exclude-address).
* Remember when each proxy was last picked, and sort by it.
* Opt-in custom routing that keeps the region bypass.
* Warn when the region rule or own direct rules bypass the proxy.
* Ask for subscription and OpenVPN credentials, trust OpenVPN servers once.
* Bypass Tailscale in desktop VPN mode, DoH for China's direct DNS.

#### Fix

* Align the auto select rows and the proxies buttons.
* Always remove the firewall when the kill switch is turned off.
* Finish the move to the core's sing-ffi bindings.
* Align the proxies menu items and size the kill switch icon like the others.
* The issues found in the third v6.0.0..main release review.
* Use the core's sing-ffi bindings on Android, iOS and macOS.
* Start the VPN again when Android ends the app's process.
* Offer the SSTP client in the config editor.
* Fix phone spoof method, move GitHub proxy to menu, redesign proxy filter.
* The issues found in the second v6.0.0..main release review.
* Bugs found in the v6.0.0..main release review.
* Download through the running connection first, also in VPN mode.
* A group takes a NODATA answer instead of asking every other server.
* Keep Latin digits in the Persian home screen widgets.
* No cut layouts on Android; Hiddify mark in iOS Control Center.
* Report connecting until the tunnel is configured.
* Publish the session only after the connect deadline is stopped.
* Append pre-services to their own list.
* Align the kill switch quick row with the chain rows.
* Log why the control channel closed and accept lowercase cipher names.
* Preserve wakes during idle connection cleanup.
* Discard screen callbacks after tunnel stop.
* Detach the dmg's volume reliably.
* Extract the Windows Flutter SDK with tar.exe.
* Ship the C++ runtime of the compiler that built the app.
* Use one font for English and Persian so lines are spaced alike.
* Extract the Windows Flutter SDK with tar.exe.
* Failures in the main CI run.
* Install Flutter from the stable channel when the job sets CHANNEL.
* Issues found testing on the lab (consent, excluded ranges, keep top, QR, route test).
* Issues found testing the changes since 6.0.0 on the lab.
* Unlimited subscriptions on the details page; screen QR on X11.
* Issues found testing the changes since 6.0.0 on the lab.
* Pin hiddify-core again at the commit that restored dropped changes.
* Bring back submodule commits that later pins dropped.
* Match lowercased Windows WFP app IDs too.
* Keep half-close and TCP Fast Open's early write under TCP masks.
* Download everything in the core, with fallbacks; no GitHub proxy for rule sets.
* Look a node's exit IP up apart from its test.
* Name Windows 11 as 11 in reports and the issue form.
* Show the auto group and the proxy on the smallest widget.
* Tidy the proxy details dialog, device info and update pill.
* Keep direct outbounds off the unblocker hop.
* Redraw the window after it hides and shows.
* Name the auto groups in the notification as the app does.
* Never route the remote DNS servers direct.
* Start in the system's dynamic colors, without a blue flash.
* Leave the connection's slow start out of the download speed.
* Read the desktop core's setup error before it is freed.
* Draw flag emoji with the app's flag font on every platform.
* Keep the client usable after Close on a network change.
* Pause the core while the device sleeps.
* Update the tray while the window is hidden.
* Keep the options still when "Hold to stop" is toggled.
* Say why a missing profile config could not be downloaded again.
* The notification's Stop stops the VPN without opening an activity.
* Don't navigate from the error page while routes are loading.
* Offer each crash once and record why Android ended the VPN.
* Build vaydns with its kcp-go fork so small MTUs work.
* Record in the app log how the packet tunnel's runs end.
* Set the system DNS for a macOS TUN made without a Network Extension.
* Show a modded server list as ModPsiphon and keep its files apart.
* Allow StartDeepSearch on the tunnel control service.
* Read WFP results as 32-bit codes on Windows.
* Treat a subscription expire below 2001 as unknown.
* Accept only 2xx answers in URL tests.
* Keep the phone layout on a foldable.
* Restore Linux VPN service access after AppImage migration.
* Match an unclean exit to the end Android recorded before the next start.
* Stop WARP endpoints from nesting each other's registration errors.
* Don't turn on Android services direct from the old Apple rule.
* Adapt to name limits and make the smart pool carry held polls.
* Name Xray subscription proxies by their remarks.
* Refuse IPv6 before the sniff unless the proxy is verified to carry it.
* Install.sh says why it needs the administrator password.
* Install.sh installs what the app needs from the system.
* Match process names case-insensitively on Windows.
* Read <connection> blocks and drop a certificate without its key.
* The battery check does not throw without UPower.
* Router mode is offered only where the kernel has nftables.
* System proxy is offered only where the desktop can set it.
* Router mode connects without the VPN or system proxy question.
* The tray's deprecation warning is not printed.
* The software renderer runs without Impeller.
* The window icon comes from the icon theme.
* The .deb depends on the libraries the app loads.
* Let the widget's Hi button run its intent instead of opening the app.
* Show a toast when a ping test fails instead of rethrowing.
* Draw the protocols tried first by their success, CDN routes included.
* Decode the logo before the first frame so it does not pop in.
* Make one-shot core calls wait for the setup after coming back.
* Record why Android ended a run that never stopped the VPN.
* Align the kill switch icon and text with the other rows.

#### Other

* Record hiddify-core release 6.1.0.
* Bump hiddify-core for the clean-clone android build.
* Record hiddify-core release 6.1.2.
* Record hiddify-core at 1d769f951.
* Bump the actions group across 3 directories.
* Move to Flutter 3.50.3.
* Update Russian translation.
* Add a macOS and Windows only build.
* Fix home widget start/stale-state bugs, remove glance_widget.
* Update the Russian translation.
* Update hiddify-core.
* Bump hiddify-core to the GPL-3.0-only license.
* License the app under GPL-3.0 only.
* Update core version to 6.1.0.
* Bump hiddify-core for the macOS find level and sing-box log labels.
* Bump hiddify-core to keep every submodule commit main pinned.
* Merge remote-tracking branch 'origin/main'.
* Update hiddify-core.
* Bump hiddify-core for handshake_via=nat64 in links.
* Ignore Firebase config files.
* Update hiddify-core.
* Update hiddify-core.
* Bump hiddify-sing-box for the tailscale build fix.
* Add an agent guide and one page per feature.
* Bump hiddify-core for Aether's handshake_via and MiM NAT64.
* Bump hiddify-core for Aether's MASQUE, WARP and Psiphon ideas.
* Update hiddify-core.
* Update hiddify-core.
* Bump the actions group across 4 directories with 9 updates.
* Update hiddify-core.
* Sync the Russian translation with English.
* Ios-full makes HiddifyCore.xcframework like ios.

## 6.0.0 (2026-12-06)

#### Fix

* Clear the newer analyzer's lints in public main's newer code. 
  _- No reassigned parameters (app builder, profile update): a local instead.
- The image picker's compressionQuality: 0 is file_picker 10's default.
- An if element in the eclipse button's rays._

* Clear the lint warnings of the newer analyzer. 
  _- await the Future returned inside try blocks (directories, uri_utils), so
  its error reaches the catch.
- No reassigned parameters (app builder, profile update, core status
  stream, CoreStatus.fromEvent): each uses a local instead. Same behavior.
- An if element in the proxy tile logo._

#### Other

* Feat(ios): the widget shows that a tap was taken. 
  _The Hi button's label is marked invalidatable, so the system dims it from
the tap until the intent is done and the widget redrawn. While the tunnel
connects or disconnects an open ring in the busy blue sits round the
button, and the state under it fades into the new one._

* Feat(android): the widget shows that a tap was taken. 
  _The Hi button and the profile and proxy cards ripple when pressed, in
their own shape, and a ring turns round the Hi button while the VPN
connects or disconnects, until the service is up or down. The Persian
layouts are regenerated._

* Feat(ios): the widget connects and disconnects without opening the app. 
  _From iOS 17 the Hi button runs an app intent in the widget: it starts the
packet tunnel with no options, which starts the core from the app's last
request, or stops it, turning always-on off first as the app does. What it
does follows the tunnel's real state. The widget shows connecting or
disconnecting until the tunnel answers. The widget extension gets the
packet-tunnel entitlement its distribution profile already has. Before
iOS 17, and with no profile yet, the button still opens the app._

* Fix(android): the widget connects without opening an activity. 
  _The widget's connect button opened ShortcutActivity, which drew a window
over the home screen on every tap (the page seemed to jump) and moved
itself to the back before the service answered. On a cold start the answer
came after that, so Android refused the foreground start from the
background and the tap did nothing until it was tried again.

The button now starts the VPN service directly with a foreground-service
pending intent, which a widget tap is allowed to do, and stops it with the
service's close broadcast. The app opens only for the VPN permission or the
kill switch's hold-to-stop. The widget is rebuilt when the service mode or
the kill switch settings change, since its button depends on them._

* Feat(settings): copy the device ID from the Device info page. 
  _Whoever shares a config locked to a device needs its ID. The device ID row
gets a copy button; it copies the stored ID, the one a locked config is
opened with, whether or not subscription requests send it._

* Fix(home): the logo keeps its space before it is decoded (#2789) 
  _The home title gave the logo SVG only a height. flutter_svg decodes it after
the first frame and until then lays out an empty box of the given size, which
had no width, so on a cold start the title stood at the left edge and moved
right when the logo appeared. The logo now has both sides. The title row is
its own widget, HomeTitle, with a test that holds the SVG back and checks the
title does not move; it fails with the old sizing._

* Fix(ci): leave SignPath's unsigned Windows files out of releases. 
  _publish-release merged every artifact of the run, so the unsigned Release
tree uploaded for SignPath (loose DLLs and EXEs) landed in the draft, and
the unsigned Setup.exe shared its name with the signed one, so either could
win. Artifacts are now downloaded one folder each, and generated-code and
windows-unsigned-* are skipped._

* Ci: a run that builds only the Google Play bundle. 

* Fix(android): no ABI splits when building the app bundle. 
  _With ABI splits on, AGP 9's optimized resource shrinking leaves one
shrunk-resources file per APK and bundleRelease fails with "Multiple
shrunk-resources files found" (issuetracker.google.com/402800800). Google
Play splits a bundle itself, so the splits are only kept for APK builds.
A local flutter build appbundle --release succeeds._

* Ci: a run that builds only the Android APKs. 

* Ci: Flutter 3.50.2. 

* Fix(ci): resolve Maven Central through Google's mirror. 
  _Maven Central answers 429 to GitHub runners for long stretches, and the
retry with a pause did not outlast it. An init script puts Google's mirror
of Maven Central first in every non-empty repository list; the original
repositories stay as fallbacks. Tested with an empty Gradle home: every
Maven Central artifact came from the mirror._

* Fix(android): non-final resource IDs, which R8's resource shrinking needs. 
  _AGP 9.3 shrinks resources with R8's optimized shrinking, which fails on final resource IDs (android.nonFinalResIds=false, kept from the 2024 upgrade), so every release build failed. No code here or in the plugins uses resource IDs in a Java switch. A local release APK builds._

* Fix(ci): the signed IPA check expects the widget extension too. 
  _The IPA now has two app extensions, the packet tunnel and the home screen widget, and the check failed on any count but one. Both are checked: bundle ID, distribution signing, App Store profile and App Group; the VPN entitlements only for the tunnel._

* Ci: a run that builds only the iOS IPA and the Android APKs. 
  _ci.yml's platforms input: ipa-apk builds just those two, with the tests, to fix them without waiting for every platform; it publishes nothing (no release, draft, store upload or cache pruning). all, the default, is the full run as before; release.yml always builds all._

* Fix(ci): build Android again when a download failed. 
  _Maven Central answered 429 Too Many Requests to both Android jobs while Gradle resolved the Flutter plugin's Kotlin, and Gradle's own retry waits only 100 ms. A build whose log shows a failed download runs again after 90 s, then 180 s; any other failure fails at once._

* Fix(ci): run the Apple jobs on the xcode-27 runner label. 
  _GitHub targets the Xcode 27 image (now on macOS 27, arm64) with the xcode-27 label; the macOS, iOS and TestFlight jobs waited in the queue on macos-27._

* Fix(ci): build Android with JDK 21. 
  _AGP 9.3's lint calls List.removeLast, a Java 21 API, and crashed on the runner's JDK 17 (lintVitalAnalyzeRelease of url_launcher_android), failing the APK and the Google Play bundle. Local builds use Android Studio's JDK 21; the app's source and target stay Java 17._

* Fix(ci): build with Flutter 3.50.1, as the app now requires. 
  _The move to Flutter 3.50 (7126cddb) left CI on 3.47.9. Its Gradle plugin rejects the Kotlin built into AGP 9.3.1 (2.2.10 below its 2.2.20 minimum), so both Android builds failed, and the user agent test failed on 3.47.9's dart:io. pubspec.yaml's environment.flutter, which the Makefile and the linux-arm64 job read, moves with it._

* Fix(ci): the iOS release check expects the widget's provisioning profile. 
  _The home screen widget added a HiddifyWidget provisioning profile to exportOptions.plist, and the codegen job's check, which listed only the app and the packet tunnel, failed every CI run._

* Build: bump hiddify-core. 
  _Comes with: encodify, config encryption for the app key (confenc) and protected runs, the build
secrets HIDDIFY_PRIVATE_KEY and PSIPHON_CONFIG, ShadowQUIC (hiddify-sing-box, ray2sing), and the
sing-box schema's x-sensitive marks._

* Feat(settings): a Device info page for the user agent, device ID and config encryption key. 
  _What subscription requests tell a provider (user agent, device ID and how it is sent) and the public key providers encrypt configs with leave General for their own page._

* Feat(proxy): know the ShadowQUIC protocol in the proxy lists and the config editor. 
  _A subscription's sq:// links now run in the core, so the app names them, shows
ShadowQUIC in keep top and the proxy list, and the config editor has its fields
and a template. Its JLS handshake checks the server by the password, so it is
not marked insecure. The editor's schema and field docs gain the shadowquic
entries from hiddify-sing-box._

* Feat(profile): encrypted and disguised configs: import, protected profiles, share dialog. 
  _Import: a pasted or scanned text is passed to the core's encodify decode first, with the device
id, and a password is asked for when the text needs one; a henc:// link is a subscription only
the core opens, and its URL is never shown.

Protected profiles: a fully encrypted profile cannot be edited, shared as a config or have its
proxies shared; it is shared only as the encrypted text it came as. A field-encrypted profile
stays editable, with its encrypted values shown locked (x-sensitive). "Unlock" makes it plain
with its decryption password. Settings shows the app's public key.

Share dialog: lock (configs: none, sensitive fields, everything), opening password (none,
device id, password), then the disguise: method and language (English, the region's and the
user's own), with the user's carrier text for invisible, stealth and mini. The QR and the text
are shown together, in two columns on wide screens, with the length, SMS count (struck out for
invisible characters) and a full-text view; everything works with a TV remote and a screen
reader._

* Chore: never commit a .env. 
  _Local build secrets (the app private key, the Psiphon config) live in a .env read by the core Makefile._

* Chore(test.configs): a plain warp://auto line in the warp config. 

* Feat(leak-test): the checks of ipleak.net. 
  _The leak test now does what ipleak.net does in a browser: the address
over IPv4 and over IPv6, and which version is tried first; the DNS
servers ipleak.net's own test sees, next to bash.ws; where the address
is, its network and time zone; the time zone and languages a browser
hands to sites; and, when the user starts it, the address a torrent
client announces to ipleak.net's tracker. The Torrent card comes last._

* Feat(leak-test): the privacy browsers in a random order, and say so. 
  _None of them comes first as if it were the pick: the order changes
each time the page opens, and a line under the list says it is random._

* Fix(profile): a subscription link with a host in another script is added. 
  _A host such as 测试.com is now stored and fetched in its Punycode form
(xn--0zwm56d.com), for links typed, pasted or opened from a deep link. Dart's
Uri percent-encoded it, which its HTTP client took for an IPv6 address with a
zone. The link check also accepts labels with two hyphens, as Punycode has.

Fixes #2720_

* Feat(proxy): run only the proxies of chosen protocols and transports. 
  _On some networks only one protocol or transport gets through (#2764).
A Protocol chip at the end of the proxy list ticks the protocols
(VLESS, Hysteria2, ...) and transports (TCP, XHTTP, gRPC, WS, ...) of
the profile's proxies, with how many each has; only those run, and
the card counts only them. The core keeps them all when none is of
those kinds. The picker of proxies also filters by transport now._

* Feat(leak-test): services run with the leak test; privacy browsers and the danger of extensions. 
  _The Services card checks by itself when the leak test runs, and again
with it. The browser card names browsers that resist fingerprinting:
Mullvad Browser, Tor Browser and LibreWolf, which make every user look
the same, and Brave, which changes what it reports for each site; and it
warns that extensions can read cookies and pages and make a browser
easier to tell apart. A YouTube Premium price and a page without a plan
have their own words._

* Feat(proxy): warn when a proxy's server needs an update. 
  _The core now names the compatibility paths a proxy takes because its server has not caught up with
a client update, once their warning has started (OutboundInfo.needs_upgrade). The proxy row shows a
"Server needs an update" mark, its details say why and by when, and the active profile card shows a
mark when a proxy in use needs one.

The first is REALITY's classical key share for servers that do not answer the hybrid ClientHello:
kept until 15 March 2027, with the warning from 5 February 2027 (#2456)._

* Feat(proxy): a rejected REALITY proxy says to get the link again. 
  _When a REALITY server does not accept the app, the core's error used to be only "x509:
certificate is valid for ..., not ...", which users read as a certificate or DNS problem
(#2729). The core now says the server did not accept the client and answered as its camouflage
site. "Why it failed" adds a translated line for it: the link is likely out of date, get it again
from the provider and check the device date and time. The core's own words stay below it._

* Feat(connection): connect again once when the VPN service went away mid-connection. 
  _A desktop VPN whose service crashed, hung or restarted (#2718) ended
with an error, and the user had to connect again by hand. The app now
connects again by itself, 3 seconds later, when the user had started
the VPN; the system usually restarts the service in that time, and the
connect starts it otherwise.

Only once in 10 minutes: a service that keeps failing ends with the
error. Not with the kill switch on, which keeps the traffic blocked
until the user connects again. A stop or a connect by the user in the
meantime cancels it._

* Fix(connection): a VPN that ended with its desktop service is a lost service, not a failed start. 
  _When the VPN service (HiddifyAdminBG on Windows, the systemd service or
the AppImage's root copy on Linux) crashed, hung or restarted while its
VPN was up, the app reported it as startFailed: "Unexpected failure"
with "startFailed - The VPN service stopped unexpectedly." (#2718). The
connection had started fine; it ended later with the service.

The new serviceLost alert becomes ConnectionFailure.serviceLost, titled
"The VPN service stopped", with the same message._

* Feat(leak-test): a Services card checks which services work through the connection. 
  _The card offers the service check for the proxy in use and runs it only when started: the
address the services see, then each service with its verdict, opening on how it was checked.

#2614_

* Feat(proxy): check which services work through a proxy, from its info dialog. 
  _The proxy info dialog has a Services button that asks the core (CheckServices) whether ChatGPT,
Claude, Gemini, Grok, Copilot, Antigravity, Netflix, YouTube Premium, Spotify, Prime Video,
TikTok, Google Search, Wikipedia editing and Steam work through that proxy, and where they place
it. It runs only while the dialog is open, and the rows fill in as each service answers.

The address the services see heads the list: flag, place, network and kind, and in full its
time zone, coordinates, datacenter/VPN/proxy/Tor/mobile and risk score. A tap on a service shows
how it is checked, every request made through the proxy with its answer, and the text the
verdict rests on; the details can be copied, and sent with "Report a wrong result".
"Request another service" opens the issues bot with a new type, t=s.

#2614_

* Fix(crash-report): offer a start that hung on Android while it hangs, and after a stop that left it behind. 
  _The platform service reports Started before the core's start ends, so the
20 s wait for its status never timed out, and a stop that leaves a start
behind takes 5 s, under the 8 s check. Check 20 s after a start, and after
any stop that took 4 s or more._

* Feat(settings): Resolve destination is on by default. 
  _The core now adds the lookup only where an IP rule (region, LAN, the user's IP rules) needs it,
and a failed lookup no longer fails the connection (#2687), so the setting can be on for
everyone: a domain whose address is in the region goes direct even when the domain is not listed._

* Fix(android): the Toggle shortcut can be added to the home screen again. 
  _The launcher asks for the shortcut from a helper activity in its own task;
moving that task to the back destroyed the helper before the result reached it.
Only a tap on the shortcut moves the task back now._

* Feat(crash-report): offer the core's report of a start or stop that hung. 
  _The core writes an operation that does not end as crash_reports/<time>-hang/go.log, with the
step it was in and its goroutines (hiddify-app#2688). On mobile, a stop that takes over 8 s, a
port still open after a stop, or a start with no status in 20 s now has the app look for new
crash reports, so the dialog offers it at once rather than at the next launch. The excerpt starts
at its "hang: " headline._

* Fix(android): a stop has the core give up the start in progress. 
  _The stop waited for the start's call into the core to return before closing the core, and
cancelling the job does not reach into the core: the core never learned of the stop. A start that
hung (hiddify-app#2688, Unblocker = WARP) kept the stop waiting, the service stayed in Stopping
with its gRPC port open, and every later connect waited behind it until the app was killed; the
app showed Disconnected after its own 12 s limit.

The stop now cancels the job, then calls Mobile.cancelStart, then waits. A start the core gives
up this way ends as cancelled, not as a failed start, so it does not raise the kill switch or an
alert: the stop tears down.

Needs hiddify-core's Mobile.cancelStart._

* Fix(proxy): name GooseRelay in the keep-top list. 

* Fix(proxy): the goal button on the card in fastest too. 
  _With the fastest goal the card showed a plain "Fastest" label, and a tap
opened the proxies page: the goal could be changed from the card only while
the main group was the balance group. The lowest group's name is now the same
goal button, with the same menu, so the card switches between all goals in
both directions (#2522)._

* Feat(proxy): know the Juicity protocol in the proxy lists and the config editor. 
  _hiddify-core now reads juicity:// links and keep top manages Juicity, but
the app had no name for the type. Juicity joins TUIC wherever the app
lists protocols: the ProxyType enum, the keep-top names, link naming, the
avatar, and the config editor's picker, essential fields (with the pinned
chain hash and underlay), TLS-required list and JSON template.

The editor's insecure mark follows the core: Juicity is always TLS, and a
pinned_certchain_sha256 counts as verified even with tls.insecure.

The editor's schema is regenerated from hiddify-sing-box's, and the
Juicity page's field docs are added._

* Feat(settings): an Auto redirect (nftables) switch for the Linux TUN. 
  _The core turns sing-box auto_redirect on wherever a Linux TUN can run it,
and the app had no way to turn it off: an options file dropped the key and
no setting sent it. With auto_redirect the TUN takes traffic before any
route is looked up, so another VPN's routes (OpenVPN, WireGuard) could be
ignored (#2489). The switch, under VPN mode's routing settings on Linux,
sends auto-redirect to the core and an options file carries it. Router
mode needs nftables routing, so the switch shows on and locked there._

* Feat(psiphon): offer any country when the chosen one has no reachable server. 
  _With a fixed Psiphon egress country, the unblocker only tries that
country's few servers (about ten for Finland), and a network may block
all of them; none of them may be reachable through a CDN either. The
deep search offered after a minute only tries the same servers again,
so the user waited with nothing loading (hiddify-app#2766).

When the search of the Psiphon unblocker gives up and a country is set,
the dialog now offers "Use any country" first, next to the deep search.
It sets the unblocker region to Auto, and the app reconnects as for any
region change. The country is not changed without asking: the user chose
it on purpose._

* Fix(profile): confirm a single subscription update with a toast. 
  _Updating one subscription from the home card or the profile's menu gave
no sign that it worked: the button's short flash was easy to miss. A
success now shows a toast; a failure still opens its dialog, and the
update of all subscriptions reports in its own dialog instead.

Closes #2748_

* Feat(profiles): update all subscriptions in a dialog that can go to the background. 
  _"Update subscriptions" now opens a dialog with a progress ring and each
subscription's step: waiting, updating, updated, or failed with its
reason. It can be sent to the background: a small pill above every page
shows the progress, and tapping it opens the dialog again.

When the run ends, the dialog sums it up: how many were updated, how many
profiles come from a file and have no link to update from, and how many
failed, with each error. The subscriptions failing for more than 3 days
are listed there, checked, to delete them in one step.

The manual run no longer goes through the scheduler's trigger, which
dropped it while a periodic run was under way: runs now queue one after
the other, so the button always updates._

* Fix(settings): explain the "Resolve destination" switch. 
  _The core now acts on it (hiddify-app #2687): a short line under the switch says it looks up domains
first so the IP rules apply to them too, at a small cost in speed._

* Feat(routing): let a subscription turn on block-quic, with a Block QUIC choice in the routing settings. 
  _#2735. A subscription may send `block-quic: true` (an HTTP header or a `#block-quic: true`
content line); only true or 1 turns it on, sent to the core as a bool. Routing gets a Block QUIC
choice: by subscription (the default), on or off; the user's on or off wins over the
subscription. Profiles without the header behave as before._

* Fix(settings): remove the "Automatically check connection IP" switch (#2559) 
  _The switch only gated the app's own IP lookup, which no widget used any more:
the IP and country shown come from the core's monitoring, so the switch had
no effect. Remove it with the dead lookup it controlled (IpInfoNotifier,
ProxyRepository.getCurrentIpInfo, the app-side IpInfo model) and the
commented-out widgets that were its last users._

* Fix(routing): send shared app lists to the issues bot as a file. 
  _"Share your changes" on the app-based routing page opened a pre-filled
issue in hiddify/Android-GFW-Apps, where issues were turned off, so the
list could not be sent; it also needed a GitHub account, which most
users in Iran do not have.

The sheet now opens @hiddify_issues_bot with t=a and then shares the
list as hiddify-apps-<region>-<mode>.json (kind hiddify-app-list,
version 1: addedPkgs, removedPkgs, app labels, build, OS) with an
issue-like caption. Continue on GitHub stays as a secondary action.
telegramReportLinkFor takes a TelegramReportType instead of a crash flag.

Fixes #2753_

* Fix(profile): put back the received-data hunks lost from the dialog commit. 
  _04ef74ea left out part of its changes to the profile parser and the
dialog notifier: onReceived, _received and showInvalidProfile were
missing or misplaced, so a clean checkout did not compile.

Refs #2689_

* Feat(settings): auto select by goal, on one page with the test interval. 
  _Support found the balancer strategies and the default proxy confusing, and
the default, balance with round-robin, moved each site to the next server;
most users with problems were fixed by switching to lowest (#2522).

The two settings are one choice now, the auto mode: Fastest (the new
default), Most stable, Spread, First working, Gaming and Streaming, which
hiddify-core maps to its groups. A saved "balance" loads as Spread and
"first" as First working. Gaming and Streaming have the core measure each
server's jitter; Gaming tests the servers every minute unless the user set
an interval. The goal and the interval are together on a new Auto select
page; the routing page links to it and the proxy card's chip switches the
goal. Choosing a goal also moves the main group to the goal's group, now or
once the core answers, since the core keeps the group's last pick over it._

* Fix(settings): list Chain in Settings before the first profile is added. 
  _Chain wraps the main profile, so its page stays closed until a profile
exists. The Settings entry was hidden in the same case, and a fresh
install looked as if the feature were missing (#2743). The entry is now
always listed; without a profile it says to add one first and opens the
add-profile sheet._

* Fix(release): take the macOS minimum in the release notes from the Xcode project. 
  _The release page still said macOS 10.15+ after the packet tunnel system
extension moved the deployment target to 12.0, so the app would not start
on the systems the page listed. The label is now read from the highest
MACOSX_DEPLOYMENT_TARGET in the Runner project, which also sets
LSMinimumSystemVersion.

Fixes #2704_

* Feat(profile): show what was received when a profile can not be read. 
  _A subscription that holds no config failed with the core's words alone,
so neither the user nor support could tell a login page from an empty
answer or a link meant for another app.

The failure now carries what the server sent, or what was pasted, and
its own dialog says what it is (empty, a web page, or no server it can
read), with steps to try and the core's reason. Its Details show the
received headers and content, with their own copy button; the content
holds the user's servers, so it stays out of the failure's text and the
logs.

Refs #2689_

* Fix(profile): a profile the core can not read is an invalid profile, not an unexpected error. 
  _addLocal wrapped its own invalidConfig failure in an unexpected one, and
a failed parse was shown with the core's "FAILED" response code in
front of the reason.

Refs #2689_

* Fix(routing): auto-selection lines ending in .* cover the installed apps under that prefix. 
  _direct_ru lists ru.* for every ru.… app, but each line was stored as a literal
package name, so it never matched an installed app and the Russia list stayed
almost empty. Patterns are now matched against the installed apps after the
list is applied and at each start, each covered app as its own auto entry.

Fixes #2664_

* Fix(review): ask for the store review only after a real use of a connection. 
  _Android asked on the first connection. The prompt now waits until a connection has been up for
5 minutes and has downloaded more than 5 MB (the core's download counter starts with each
connection), and both start again on every new connection. It is still asked once: a request
the system took marks it done; one refused because the app was in the background or a request
was still open is tried again on a later stats update._

* Feat(ios): adopt the UIScene life cycle. 
  _Apps built with the coming Xcode no longer start without a scene manifest. Info.plist declares
one scene with Flutter's FlutterSceneDelegate, and since the engine now comes up with the scene,
after launch, the plugins and the app's own channels register in
didInitializeImplicitFlutterEngine on the implicit engine's registry._

* Fix(proxy): show a cached country that comes without an IP. 
  _The core now gives a proxy named with a flag ("🇺🇸 150 - US - Hysteria2/QUIC") that country as
cached IP info, with no IP, until its lookup answers. The row showed the faded cached flag only
when the cached info had an IP, so these proxies showed an empty square. A cached country is
enough._

* Build: move to Flutter 3.50. 
  _- Material and Cupertino come from material_ui and cupertino_ui, which 3.50 split out of the SDK
  (package:flutter/material.dart is deprecated). flutter_markdown_plus and window_manager still
  read the legacy theme, so the app wraps its pages in MaterialUiCompatibilityBridge until they
  move.
- The arrow keys leave a text field again: 3.50's EditableText looks up the vertical caret
  action under ExtendSelectionVerticallyToAdjacentLineIntent, and the override typed for it no
  longer matched (a cast error on every up or down arrow).
- Android: AGP 9.3.1 with its built-in Kotlin (3.50 rejects AGP below 9.1.1) and Gradle 9.5.
  Wire 6.4.7 is the first that works with the built-in Kotlin and still compiles against SDK 36.
  in_app_review applies the Kotlin plugin itself, so the store review moves to
  advanced_in_app_review. The native Sentry close channel goes with the native Sentry SDK.
- Plugin majors the built-in Kotlin needs: file_picker 13 (static API, saveFile writes the file
  on every platform), share_plus 13 (SharePlus.instance), package_info_plus 10. Those need win32
  6, so the Windows URL protocol code moves to its API, and launch_at_startup, which pins win32
  5, is vendored in third_party/ on win32_registry 3. json_path 0.9 for file_picker's
  dependencies; go_router 18, upgrader 14, accessibility_tools 3, dynamic_color 2.1,
  flutter_typeahead 7, app_links 7.2.
- iOS and macOS: Swift Package Manager is the default, and flutter migrated both projects; the
  plugins without a package still come from CocoaPods.
- Riverpod 3 leftovers from the merge: valueOrNull is value, AutoDisposeNotifier is Notifier._

* Fix(core): a paused gRPC stream no longer stalls every call on the channel. 
  _cancelOnUnsubscribe passed a listener's pause on to the gRPC call. http2 gives the connection's
flow-control window back only for data its listener took, so once the core had sent 64 KB into a
paused call no other call on the channel got an answer. Riverpod 3 pauses a provider's stream
whenever nothing visible listens to it (the home page under the proxies page, a provider kept
alive after its page closed), and one proxy list is hundreds of KB: the proxies page showed "No
proxies available", the active proxy "Not responding", and selecting a proxy timed out with
DEADLINE_EXCEEDED while the core itself answered at once.

The call is now read on while its listener is paused, holding only the last events for it (the
last one for the state streams, up to 1000 lines for the core log), and they are delivered on
resume or before the stream ends._

* Merge branch 'main' of https://github.com/hiddify/hiddify-app. 

* Merge pull request #2776 from hiddify/docs/readme-5.9-downloads. 

* README: all Linux downloads of the latest release and the one-line install command. 
  _Adds the AppImage arm64, Deb arm64 and RPM x64/arm64 files to the download
table in every language, plus the install.sh command for macOS and Linux.

Closes #2580_

* Merge branch 'main' of https://github.com/hiddify/hiddify-app. 

* Merge pull request #2775 from veto9292/chore/flutter-3.47. 
  _chore(build): upgrade to Flutter 3.47 and Riverpod 3_

* Chore(deps): refresh pubspec.lock. 
  _pub get re-resolved the lock after the rebase: drift 2.35.4, drift_dev
2.35.3 and other patch releases within the pubspec's ranges._

* Fix(profile): reset the add retry only when loading really changes. 
  _Riverpod 3 also calls listenSelf for a provider's first value, while it
builds, and changing another provider (addProfileRetryProvider) then throws
"Tried to modify a provider while the widget tree was building" at
startup. The reset is meant for the add starting or ending only._

* Refactor(ui): ambient motion reads TickerMode.getValuesNotifier. 
  _TickerMode.getNotifier is deprecated in Flutter 3.47._

* Refactor(crash-report): send diagnostics with the Dart Sentry SDK. 
  _sentry_flutter is gone; SentryClient and the event types come from the
sentry package with the same API._

* Chore(db): database recovery on sqlite3 3. 
  _sqlite3 3 bundles SQLite through its build hook, so the old-Android
workaround of sqlite3_flutter_libs is gone, and a database is closed with
close() instead of the deprecated dispose()._

* Refactor(ui): Material icons in public main's newer code. 
  _The crash report, trace session, about, logs and proxy info screens used
Fluent icons, whose package the upgrade dropped. Same icons as the rest of
the app got in 1b3706d4._

* Chore(deps): move public main's newer code to Riverpod 3. 
  _valueOrNull -> value, the family provider called as a function, and the
imports Riverpod 3 needs (select comes from hooks_riverpod) or no longer
needs, in the code that landed on main after the upgrade began._

* Chore(analysis): skip the native platform folders. 

* Refactor(ui): use Material icons and in-app SVG logos, drop three icon packages. 
  _- fluentui_system_icons: its 57 icons become their closest Material icons,
  mostly the _rounded ones the app already uses.
- font_awesome_flutter: the JSON editor's carets become arrow_drop_down and
  arrow_right.
- simple_icons: the provider badges and the Telegram/GitHub support icons are
  Simple Icons SVGs (CC0) in assets/images/orgs, in the same brand colors.
  Azure, AWS and Oracle, which simple_icons removed at the brands' request,
  come from Simple Icons 10._

* Refactor(core): report to Sentry with the Dart SDK only. 
  _sentry_flutter 10's native SDK needs Android minSdk 26 (the app supports
24), and through jni a JDK for desktop builds (the reason for bee8c9ba).
The Dart-only sentry package needs neither, so minSdk stays 24.

Flutter and uncaught errors already reach Sentry through the logger's
sink. Lost: native crashes that kill the process (Go core, Kotlin), ANR
reports, the exact device model, and the tap breadcrumbs of
SentryUserInteractionWidget._

* Refactor: drop imports that riverpod_annotation already provides. 

* Refactor: replace APIs deprecated in Flutter 3.47 and drift 2.35. 
  _- TickerMode.getNotifier/of -> getValuesNotifier/valuesOf(...).enabled.
- ReorderableListView.onReorder -> onReorderItem, which already gives the
  index after the removal, so RulesNotifier.reorder no longer subtracts one.
- The migration test closes the raw database instead of disposing it._

* Fix(android): compile plugins that pin compileSdk below 34 against 34. 
  _flutter_displaymode, flutter_keyboard_visibility and flutter_native_splash
pin 31 or 33, and the AndroidX libraries the app resolves need 34; AGP 9
fails their AAR metadata check. 36 is not used: installed_apps does not
compile against it (PackageInfo.applicationInfo is nullable there)._

* Chore(deps): upgrade file_picker to 10.3.10 and dynamic_color to 1.9. 
  _Both pinned an old compileSdk (34 and 31) while their AndroidX dependencies
need 36, which AGP 9 rejects. 10.3.10 keeps the FilePicker.platform API
(11 makes it static); 9's web blobs and 10's compression default don't
affect the app._

* Fix(core): startup under Riverpod 3's provider life-cycle. 
  _Found by running the app on Windows:
- bootstrap listens while it awaits a provider's future. Riverpod 3 pauses
  a provider nobody listens to, and a paused StreamProvider (the active
  profile) never completes, so startup hung before runApp.
- WindowNotifier calls its own show() instead of reading its provider:
  Riverpod 3 asserts that a provider does not depend on itself.
- hiddifyCoreService drops dependencies: it is never scoped, and in
  Riverpod 3 the list makes every provider that watches it fail._

* Fix(windows): bundle the native assets next to the exe. 
  _sqlite3 3 ships sqlite3.dll through a build hook, and the Windows CMake
file predates Flutter's install step for native assets, so the app could
not open its database. The block is Flutter's own template; Linux has it._

* Fix(models): turn off copyWith on the one-case failure unions. 
  _freezed 4 builds their copyWith on the abstract base class, which does not
compile (the analyzer misses it; the compiler and the tests catch it).
Nothing copies these failures._

* Chore(deps): move to Riverpod 3, freezed 4 and the analyzer 14 generators. 
  _Flutter 3.47's SDK uses dot shorthands, which analyzer 7 (freezed 2,
riverpod_generator 2) can't read, so build_runner crashed. The generators
now run on analyzer 14: freezed 4.0.3, riverpod_generator 4.0.9,
json_serializable 6.15, drift_dev 2.35, build_runner 2.16.

- drift 2.35 needs sqlite3 3, so drift_flutter goes to 0.3 and the retired
  sqlite3_flutter_libs is dropped. No schema change.
- Translations come from the slang CLI (make translate) before build_runner:
  slang_build_runner writes them in a post-process step that other builders
  can't read, and riverpod_generator now needs the real types.
- build.yaml keeps Riverpod 2's provider names (fooNotifierProvider).
- Riverpod 3 migration guide: valueOrNull -> value, legacy import for
  StateNotifierProvider, ProviderObserverContext, Ref without a type,
  family providers called as functions, automatic retry turned off.
- Two switch statements gain a no-op default: AsyncValue and
  AppUpdateState are sealed now, so the switches must be exhaustive._

* Refactor(models): mark freezed classes abstract or sealed. 
  _freezed 3 requires the keyword; freezed 2 accepts it too._

* Fix(proxy): square flags from world_flags, the lion and sun from the app. 
  _The hiddify-com fork of circle_flags only added Iran's lion and sun flag, and
its build.yaml (left out of pub.dev releases) makes the new build_runner
fail. circle_flags 5 and later bake a circle mask into every SVG, so the
routing page's rounded-square flags showed as circles, and 4.0.2, the last
release without it, ships that build.yaml too. world_flags draws square
flags with their whole proportions. countryFlag() picks the app's lion and
sun SVG for Iran, and clips each flag to the shape its caller asks for,
with the text direction a BorderRadiusDirectional needs._

* Chore(deps): upgrade font_awesome_flutter to 11 and simple_icons to 16. 
  _IconData is final since Flutter 3.44, so FontAwesome icons need FaIcon.
simple_icons 16 removed the Amazon, Azure and Oracle icons, so those
providers show no badge, like any provider not on the list._

* Chore(android): move to Gradle 9.3.1, AGP 9.1.0 and Kotlin 2.4.0. 

* Chore(build): upgrade sentry_flutter to 10.3.0. 
  _Sentry 8 sets Kotlin languageVersion 1.6, which Kotlin 2.4 rejects.
Sentry 9 was dropped in bee8c9ba because its jni 0.14 forced a JDK on
desktop builds; Sentry 10 uses jni 1.x, which builds without one.
SentryEvent.copyWith is gone in 10, so the filter sets the user directly._

* Chore(build): require Flutter 3.47.9. 

* Style: format the Telegram channel dialog. 

* Fix(logger): every log line carries its error, not only the log file's. 
  _The error was appended only for the log file, so the in-memory log and the
reports showed "failed to update profile" without saying what failed. It is
left out when the message already quotes it._

* Fix(desktop): start and stop the proxy engine one at a time. 
  _A connect while the last engine still exited, or two connects at once,
started a second engine process that lost the engine's port: the connect
failed with "bind: Only one usage of each socket address", and a
disconnect during a start left the started engine running with the
system proxy set. The retry for a taken port also missed the Windows
wording of the error. (hiddify-app#2721)_

* Fix(core): coming back to the app sets the core up only once the close of going away has ended. 
  _Going to the background closes the app's own core and coming back sets it up
again, and neither waited for the other. Switching away and back quickly set
up while the close was still on its way: the setup found the server up and
kept it, then the close stopped it, and every call to the core (a
subscription update) was refused until the app was closed.

Fixes hiddify/Hiddify-Manager#5723_

* Fix(android): a network change no longer blocks the main thread in the core. 
  _The network callbacks ran on the main looper and told the core the new
default interface from there, ten times per change, as the retry loop had
no exit once the interface was found. A busy core then held up the app's
broadcasts until Android reported it not responding (ANR on SCREEN_ON).

The callbacks now run on their own thread, and the interface is pushed once.

Fixes #2754_

* Fix(android): a denied notification permission no longer blocks connecting. 
  _With "Display speed in notification" on (the default), denying the
notification permission failed the start with "No notification
permission". After two refusals Android answers "no" without showing
the dialog, so every connect failed and the error offered no way out.
A VPN foreground service runs without the permission; its notification
is then shown only in the task manager. The start now goes on either
way. Drops the unused legacy permission request paths that failed the
same way.

Fixes #2758_

* Feat(subscription): send a device id (HWID) to subscription panels, and let the user agent and HWID be set. 
  _Panels such as Remnawave limit the devices of a subscription by the x-hwid
header, and some refuse a subscription without it. A subscription request,
in the core and here, now carries x-hwid, and nothing else about the device.

By default each host gets its own id: an HMAC of the host keyed by the
device id, random and made on first use, so two providers cannot tell they
see the same device, while one sees the same id on every update. No hardware
id goes into it. With "a different device ID for each provider" off, the
device id is sent as it is to every host, for one copied from another app.

Settings > General: the subscription user agent, editable, with common ones
(mihomo, clash-verge, sing-box, Xray, v2rayNG, Happ...) offered; sending the
device id, on by default; a different id per provider, on by default; and
the device id, which the user can set to any value or reset to a new random
one. The device id is left out of diagnostics reports.

Refs #1702_

* Fix(core): a failed core setup is the error of a profile import, not an uninitialized client. 
  _validateConfigByPath set the core up again when its call failed, ignored the
result of that setup and called the client the failed setup never made: adding
a profile failed with "LateInitializationError: Field 'fgClient' has not been
initialized" instead of the reason the core could not start (#2707)._

* Build: bump hiddify-core. 
  _Brings the sing-box hot reload that sets a new log level on the running
log instead of refusing it, so turning detailed logging on or off no
longer restarts the connection (hiddify-app #2712), with the core's other
fixes since the last bump._

* Fix(diagnostics): a report includes the VPN service the app lost. 
  _When the VPN service stopped unexpectedly, the app dropped it and no longer
had a background core, so the report left out the service's own crash
reports and log: the only record of why it stopped (#2718). The service
starts again by itself, and the report now asks it on a channel of its own._

* Fix(report): what was written in Report a problem is kept until it is sent. 
  _The description lived only in the dialog, and the dialog is left to make
the problem happen under detailed logging, so the text was gone on return
(hiddify-app #2712). It is now a draft in the preferences, there again
after the app was closed too, and cleared once the report went out; the
diagnostics show it only as set._

* Feat(crash-report): keep a native crash's signal and backtrace. 
  _A native crash was recorded only as Android's exit description, usually just
"crash", which cannot tell where it happened. From Android 12 on, decode the
tombstone Android gives the app and keep the signal, abort message, cause and
the crashing thread's backtrace. Registers, memory, maps, logcat and open
files are not decoded, so they never reach a report._

* Fix(android): register the widget observer once the service has a Context. 
  _BoxService is built in VPNService's and ProxyService's constructors, before
Android attaches the service's Context. observeForever calls the observer at
once, so the widget read SharedPreferences on a null base context and every
start of the service crashed with a NullPointerException. Register it in the
service's onCreate and remove it in onDestroy._

* Fix(linux): fall back to Flutter's software renderer when GTK has no OpenGL. 
  _On Wayland with Mesa 26.3.1, GTK 3 cannot create a GL context, and Flutter's
view then has no compositor and stays black. Probe the same call before the
view is created and choose the software renderer when it fails.

Fixes #2650_

* Feat(settings): trusted root certificates setting, Chrome's list by default. 
  _The core trusts Chrome's root list unless the user picks Mozilla's or this
device's (Settings > General > Trusted root certificates). Chrome's list
leaves out roots that vendors or states add to a device.

Refs hiddify/hiddify-core#182_

* Ci(winget): publish releases to Hiddify.App and pre-releases to Hiddify.Next. 
  _The old token was dead, the job passed the tag with its "v" as the version, and the default
installer pattern also took the MSIX. Only the Inno setup is published now, from the
hiddify-com fork._

* Build(packaging): remove the kill switch's firewall rule when Hiddify is uninstalled. 
  _The rule outlives the app and its service, so with them gone nothing
would remove it and the computer would stay offline. The Windows
uninstaller runs `admin_bgservice killswitch release`, and removing the
.deb deletes the nftables table; an upgrade keeps the rule, which the new
service takes over._

* Feat(apple): the kill switch through Apple's includeAllNetworks. 
  _On iOS, and on macOS with the Network Extension, the Mac App Store build
among them, the kill switch is the one Apple gives a VPN app: the VPN
profile's includeAllNetworks sends all traffic into the tunnel and
drops it while the tunnel is down, until the user disconnects, and
excludeLocalNetworks lets the local network through when allowed. No
firewall rule and no administrator rights. The tunnel tells the core,
whose own connections then go into the tunnel too.

The profile follows the settings on every connect and as soon as the
user changes them, so turning the kill switch off lets the traffic out
also while a tunnel is down._

* Feat(android): the kill switch blocks traffic while connecting and after a crash. 
  _With the kill switch on, the service keeps a TUN that takes every app's
traffic and drops it while the core starts or reloads, and after the
core stops by itself (a crash, a failed start or reload), so nothing
goes out around the tunnel (hiddify-app#2486). The notification says so.
The block goes when the core's TUN replaces it, when the user stops,
when the kill switch is turned off, or when Android revokes the VPN.

While blocked the local network still gets through, unless the user
turns that off. Android's own VPN settings (Always-on VPN, Block
connections without VPN) open from the app, for the time Hiddify does
not run at all.

The tile, the notification and the widget open the app only while
holding to stop is on._

* Feat(kill-switch): its own settings page, a warning, the firewall check and removal. 
  _The kill switch moves from the inbound settings to a page of its own in
the main settings:

- a card with the switch, and how it protects the user
- options: the firewall rule and its check (computers with the VPN
  service), the local network exception, holding to stop, and showing it
  in the quick settings; on Android, Android's Always-on VPN; on Apple's
  VPN, a line that the system keeps it
- a link to the leak test

Turning it on first shows what it means: no internet while the VPN is
down, VPN mode only, administrator rights on a computer (or the system's
own blocking on Apple's VPN), the region's sites through the proxy, and
holding the button to stop.

The quick settings show its row, a shield that closes and lights up,
with turning hints, only while it is on or when the user keeps it there.

Off, the firewall rule goes at once: through the VPN service, else the
administrator prompt (Linux, macOS), else the user is told how; a rule
left by a crash, while the service was down, goes as soon as the
service answers again, also after the app starts. A profile does not
turn the kill switch, its firewall or the local network exception on or
off._

* Feat(android): the kill switch opens the app instead of stopping. 
  _With the kill switch on, the quick settings tile, the notification's
Stop, the home screen widget and the launcher shortcut open the app,
which says how to stop (hold the button, or turn the kill switch off in
the quick settings), instead of stopping the VPN. A widget link that
asks to disconnect shows the same hint.

The notification's Stop goes through ShortcutActivity now: a broadcast
started from a notification may not open an activity on Android 12+._

* Feat(kill-switch): a kill switch that keeps the VPN and stops only on hold. 
  _A new setting, Kill switch and no leak, in the quick settings and the
inbound settings. While it is on:

- the core runs in VPN mode (router mode stays), with strict routes and
  no region bypass: neither the core's region rules nor the region rule
  of the routing list; a profile's settings do not undo it
- the mode can not be changed in the quick settings, the settings page
  or the tray, and the desktop admin prompt no longer falls back to the
  system proxy
- a tap on the home button says how to stop instead of stopping; holding
  it fills the face and closes a ring round it, and the connection stops
  once the ring is full
- the tray's Disconnect opens the window with the same hint

It is not part of the settings import and export._

* Feat(leak-test): show whether the DNS server of the settings answers. 
  _The DNS check counted any public resolver as safe, so a custom DoH that
failed through the proxy, with a fallback answering in its place, looked
fine (#2682). The check now finds the remote DNS the core uses (the
profile's, when it sets one), and tells whether its network answered the
test's names; when a fallback did, the result is unsure and says so.

On Android, which leaves the app out of its VPN, the test's names are
now looked up through the local proxy's UDP relay, which the core takes
to its own DNS. Before, only the proxy server's resolver showed there,
never the DNS server of the settings. The SOCKS5 UDP exchange moves out
of the STUN client for both to use._

* Fix(linux): use the GTK header bar only on GNOME, so KDE Wayland gets its native title bar. 
  _On Wayland the window always got a client-side header bar, which on KDE
Plasma showed an Adwaita bar with no window buttons. Pick the header bar
from XDG_CURRENT_DESKTOP on Wayland, as X11 already did from the window
manager name; elsewhere GTK asks the compositor for its own decorations.

Fixes #2675_

* Fix(windows): keep the portable build's settings in its own folder. 
  _The Windows shared_preferences plugin always writes
%APPDATA%\Hiddify\hiddify\shared_preferences.json, so the portable zip
left its settings in AppData; the "portable." key prefix only kept them
apart from the installed build's (#2695). The portable build now keeps
them in its data folder, and moves its keys out of the AppData file on
the first run (the file is deleted when nothing else is left in it).

The data folder also follows the coming zip layout: an executable in
an "app" folder keeps its data in "data" beside it, so a new release
replaces only "app". An older "hiddify_portable_data" next to the new
"app" folder is renamed to "data"; the old flat layout keeps its folder._

* Fix(ios): name the iOS app bundle Hiddify.app instead of Runner.app. 
  _On Apple Silicon Macs the iPhone/iPad app installs as /Applications/Runner.app,
and the native Mac app, which shares its bundle ID, then updates it in place and
keeps that name (#2699)._

* Feat(leak-test): check for DNS and WebRTC leaks, with fixes for each. 
  _A page, opened from the home bar or the connection health sheet, runs
once connected and shows pass, unsure or leak per check (#2614):

- What sites see: the exit address next to the real one, and the
  country the device is likely in.
- DNS: the resolvers that answer the device's lookups (bash.ws),
  grouped by network, each tagged as the proxy's, a public DNS
  service, the user's network or the user's country.
- WebRTC: the IPv4 and IPv6 addresses a STUN server sees, as a browser
  would hand them to sites.
- Browser: advice and a link to EFF's Cover Your Tracks for
  fingerprinting and cookies, which an app can not measure.

Each leak says how to fix it: VPN mode, the DNS or routing settings.

The country comes from the mobile network, the SIM, the time zone
(IANA or Windows names), the region setting and, only when nothing
else names one, the language; read on the device, nothing is sent.

Android leaves the app out of its own VPN, so there the probes go
through the local proxy (SOCKS5 with UDP associate for STUN); when it
is closed, the page offers to open it._

* Feat(widget): home screen widgets for Android and iOS. 
  _Laid out as the app's home page: the profile on top (opens the profile
list), the Hi button in the middle (connects or disconnects), the state
and ping under it, and the active proxy at the bottom (opens the proxy
list). Extra security and unblocker show as on the app: a badge on the
button and the hop's row on the proxy card.

- Android: RemoteViews layouts from 4x1 to tall 4x4, picked by size; the
  button toggles the VPN without opening the app, as the quick settings
  tile. Persian layouts in Shabnam (tool/gen_widget_fa_layouts.py).
- iOS: a WidgetKit extension with small, medium, large and lock screen
  faces, sharing the app group store with the app and the packet tunnel.
- The app sends a snapshot only when what the widget shows changes; the
  VPN service and packet tunnel report their own start and stop, so the
  widget stays right with the app closed. No polling, no update period.
- Taps open hiddify://widget/<action>, handled in the router._

* Fix(analytics): turning analytics off no longer freezes Android. 
  _sentry_flutter closes the native SDK on the main thread, and sentry-java's
close waits up to 17 s for a send that a blocked network holds, so Android
showed "not responding" (#2645). The native SDK is now closed on the
platform channel's background queue first, without flushing what it has not
sent, since the user asked it to stop sending._

* Feat(profile): build a profile from proxies in the new profile sheet. 
  _Manually now offers "Build a profile from proxies" above the subscription
link: it opens the config editor on an empty profile and saves the proxies
added there as a local profile._

* Feat(profile): edit a profile's proxies in forms built from the core's schema. 
  _The config editor lists the outbounds and endpoints with their tag, protocol
summary (VLESS · WS · REALITY) and server, and marks the ones that are not
secure. A tap opens a form built from the schema, with each field's label and
description, its TLS, transport and multiplex panels, the connection options
and an option search; the JSON tree stays one tap away. Add proxy picks a
protocol and walks through server, account, transport and security, then opens
the draft in the form. Each protocol links to its docs on hiddify.com or
sing-box.sagernet.org._

* Build(profile): generate the config editor's schema and field docs. 
  _tool/config_editor/gen_config_editor_assets.py trims hiddify-sing-box's
docs/schema.json to the Outbound and Endpoint defs (168 KB) and writes English
labels and descriptions keyed by JSON path (vless.uuid, *.tls.server_name,
*.transport[ws].path) from the core's docs, with field_docs.manual.json on top.
make config-editor-assets runs it._

* Fix(proxies): the deep search prompt says the search took a minute. 
  _The core now offers the deep search after a 1 minute search instead of
3 (hiddify-app#2652), so the prompt no longer says "a few minutes", in
English, Persian and Chinese._

* Feat(crash-report): name a VPN service that ended without stopping. 
  _The core lists in unclean_exits/ a run that ended while it ran: iOS
ended the network extension, or it crashed (hiddify-app #2635). The
report dialog now says so for it, instead of reading a file that is not
a log._

* Fix(ios): the network extension tells the core the app's version. 
  _The core now runs the OOM killer in the extension and keeps its reports
in oom_reports/. A report names the build it came from, and one of
another build is not taken for this one's, as in sing-box for Apple: the
extension passes CFBundleVersion and CFBundleShortVersionString to the
core's Setup._

* Chore(i18n): translate the missing Simplified and Traditional Chinese keys. 

* Fix(profile): pasting several subscription links no longer freezes the app. 
  _The URL check ran on the whole pasted text, and its regex matched the same
text in many ways, so a second line made it backtrack for seconds on the UI
isolate; on 32-bit Android TV this ended in an ANR. Each part of the regex now
matches one way only and accepts exactly the same strings.

Fixes hiddify/hiddify-app#2657_

* Fix(tv): arrow keys leave a text field once the caret cannot move. 
  _A text field took all four arrow keys for its caret, even with nowhere
to go, so a TV remote could never move the focus out of one: the crash
report dialog's Continue could not be reached. On Android an arrow the
caret cannot use now moves the focus, as in an EditText.

Fixes #2658_

* Fix(proxy): the core's lowest and balance groups show in the app language. 
  _The core names its own groups "lowest" and "balance" and sends a spreading
balancer's strategy ("round-robin") where a group's chosen server goes. The
proxy list, the home card, the health sheet and the proxy info dialog showed
these config tags as they are, in English in every language. They now show
the default proxy setting's names and the translated strategy; a profile's
own groups keep their names. The balancer strategies are translated in
Simplified and Traditional Chinese.

Fixes #2655_

* Chore: update macOS runner version to macos-27 in workflows. 

* Docs(windows): the portable zip's launcher is signed by SignPath too. 

* Ci(windows): SignPath signs the portable zip's launcher. 
  _The launcher is built outside the Release tree, so signpath_tree.ps1 sends it with the tree (-Extra) and puts the signed copy back where it was built; the zip then carries it signed as Hiddify.exe._

* Feat(windows): portable zip with an app folder and a launcher. 
  _The portable zip now unpacks to

  Hiddify\Hiddify.exe   a small launcher (windows/launcher)
  Hiddify\app\          the whole release
  Hiddify\data\         settings and profiles, made on the first run

so a new release replaces only the app folder and keeps the data
(#2695). The launcher starts app\Hiddify.exe and passes its arguments
on; a shortcut can not do this, as it holds an absolute path that breaks
once the folder is moved.

The launcher is built with the app but not installed into the Release
tree, so Setup.exe and the MSIX do not carry it; windows-zip-release
copies it into the zip and stops when it was not built._

* Docs(windows): SignPath setup and what the release job does with it. 

* Ci(windows): sign the Windows release with SignPath. 
  _When the repository variable SIGNPATH_SIGNING_POLICY_SLUG is set, a release
build has SignPath sign it instead of the PFX:

- the Release tree's unsigned PE files and the Inno Setup engine (Setup.tmp,
  unins000.exe) go to SignPath once (artifact configuration release-tree);
  the fastforge hook puts the signed copies back after every rebuild and
  fails when a rebuilt file differs from the one that was signed
- Setup.exe is signed afterwards (artifact configuration setup)

The artifact configurations are in windows/signpath/. The MSIX package
signature stays on the PFX; the Store re-signs it._

* Merge pull request #2662 from ArtemChikolaev/fix/config-editor-ascii-digits. 
  _fix(profile): keep ASCII digits readable in the config editor_

* Style(profile): format the config value menu item. 

* Fix(profile): keep ASCII digits readable in the config editor. 



## v5.9.15 (2026-11-19)

#### Other

* Perf(ui): endless animations stop only under 5% battery, not in battery saver. 

* Feat: update hiddify-sing-box submodule to latest commit. 

* Docs: the Linux AppImage link points at the file's current name. 

* Fix(crash-report): the report dialog reads what it needs before waiting, so closing it meanwhile does not throw. 

* Feat(logs): on Android TV a shared log or diagnostics zip downloads on the phone from a QR code. 
  _A TV has no share sheet worth the name, so saving a file there shows a QR code instead: the file is served on the local network at a secret address while the dialog is open, and a phone on the same Wi-Fi scans it to download._

* Feat(proxies): change the Psiphon hop's country from its details on the home page. 
  _When Psiphon runs as extra security or unblocker, the hop's proxy details
show a Change country row with the current country and its flag. Picking
another one saves it and reconnects, as from the chain settings._

* Feat(proxies): offer a deep search when a WARP or Psiphon search gives up. 
  _The core now says when a proxy's search for a way through (WARP's
endpoint scanner, Psiphon's CDN edge scanner as the unblocker) found
nothing within its search time (OutboundInfo.deep_search_available),
and starts a deep search on request (StartDeepSearch). A deep search
has no time limit and may take hours and use a lot of battery and CPU,
so the app asks first: when the unblocker hop offers one, or when no
proxy answers and one of them offers it. It asks once per proxy and
connection.

The Dart stubs of hcore.proto and hcore_service.proto are generated
again for the new field and RPC only. Strings in English and Persian._

* Feat(proxies): "Test again" on the sleeping proxies card runs a full test. 
  _The card that says how many proxies are taking a nap gets a button that
tests every proxy of the list, the sleeping ones too, instead of the
quick test of the pick, which stops at the ones that were slower last
time. The core loads the sleeping ones a few at a time for it, and one
that answers takes a free place or the place of the slowest running
one. While the results come in the button says how many are left; it
stops waiting after two minutes._

* Test(intro): the Start button does not cover the page on an Android 7 phone. 

* Fix(linux): the RPM drops the launchers the AppImage wrote, so its own entry is the one shown. 
  _The AppImage writes ~/.local/share/applications/hiddify.desktop (marked
X-AppImage-Name), which has the same desktop id as the RPM entry and hides it:
after moving from the AppImage to the RPM, the dock kept the AppImage launcher,
without StartupWMClass, and the generic icon. %post now removes those, as the
.deb already does, and leaves every other user file alone._

* Feat(proxies): mark the proxies that are not secure, and say why. 
  _A proxy anyone on the way can read looked like any other in the list: SOCKS, VLESS or Trojan
without TLS, Shadowsocks with method none, TLS in insecure mode without a pinned certificate.
The core now sends the reason in OutboundInfo.insecure_reason. Such a row wears a red
"Not secure" mark; a tap on it explains the reason in plain words, and the proxy's details show
the same note. A core without the field marks nothing._

* Fix(intro): the Start button is in the bottom bar, not floating over the footer. 
  _On a short screen (Android 7 at 360x640 dp) the floating button covered the footer
text, which the page could only be scrolled clear of by hand. The body is now the
space above the button._

* Fix(linux): the RPM's desktop entry names the window class, so the dock shows the icon. 
  _fastforge's RPM maker has no startup_wm_class option, so hiddify.desktop had no
StartupWMClass. The window's app id is app.hiddify.com, which GNOME and KDE could
not match to it, and showed a generic icon. %post adds the line (the .deb already
has it); it is safe to repeat._

* Fix(crash-report): the report dialog reads its trace notifier before dispose. 
  _The notifier was a late field, read for the first time in dispose, where
ref can no longer be used: closing the dialog after a report was made threw
'Cannot use ref after the widget was disposed'. Read it in initState._

* Fix(profile): the free profile list downloads in the core first and logs its failures. 
  _The core trusts the roots it ships, which Android 7.0 lacks for Let's Encrypt; the download
fell back to Dart without a word in the log when it failed._

* Fix(crash-report): an old crash is not offered again after an upgrade. 
  _A crash from an older version, or more than a day old, is dropped: the app's own crash files are deleted and the core's archived reports are skipped._



## v5.9.11 (2026-11-17)

#### Other

* Feat(chain): the unblocker icon at rest shows its door open with the traffic waiting. 
  _Shut and empty, it was a bare line._



## v5.9.9 (2026-11-17)

#### Other

* Test: the fake download client takes the new retry parameter. 
  _flutter analyze failed in CI: _DownloadClient.download no longer matched
DioHttpClient.download after it gained retry. Also sorts imports and drops
a redundant DateTime argument the analyzer flagged._

* Feat(crash-report): the core ends a trace session by itself. 
  _The end of a trace session and the level before it go to the core with
the settings (log-level-until, log-level-after), so the core goes back
at the end also while the app is closed and the VPN still runs; the
app's own timer ended it only while the app ran.

A session starts with its end before the level and ends with the level
before the end, so each changes the core's settings once: one reconnect,
not a second change the reconnect's 100 ms throttle could drop._

* Add new translations and update existing ones for Uzbek, Simplified Chinese, and Traditional Chinese. 
  _- Added new phrases related to proxy status and user notifications in Uzbek (uz.i18n.json).
- Updated existing translations and added new phrases in Simplified Chinese (zh-CN.i18n.json).
- Updated existing translations and added new phrases in Traditional Chinese (zh-TW.i18n.json)._

* Feat(profile): a failed subscription download says why and what to try. 
  _Adding a profile whose server did not answer kept "Adding profile…" for
two minutes (four attempts of up to 30 s), then said only "Connection
timeout" (App Review rejected 5.9.8 for it).

- The core downloads the subscription first, over gRPC (FetchUrl), with
  Chrome's TLS handshake, which some networks let through when they drop
  Dart's; when it fails, the app downloads it, once, without retries.
- A failure that may pass (a timeout, a cut connection, 5xx, …) is tried
  once more; the sheet shows the attempt that failed meanwhile. A 404 or a
  403 is not tried again.
- When both fail, a dialog tells, in plain words, what happened, where on
  the way from the device over the internet to the VPN provider it stopped,
  the error number (ERROR 403, ERROR CONN_RESET, …), and what to try; the
  technical details of both downloads are folded away, and Copy details
  copies all of it. The link is left out: it carries the user's token.
- English and Persian text.

Needs hiddify-core with FetchUrl; the hiddify-core pointer is not bumped._

* Fix(dialog): an error message in Persian or Arabic reads right to left. 
  _The error dialog showed every message left to right, which suits a
technical message but garbles a translated one. A message that starts in a
right-to-left script now reads right to left; the others stay left to right._

* Fix(windows): a core that dies without a Go crash says why. 
  _39f78fe0 and hiddify-core 2a9a61a show the panic line of the core's Go crash
output, but on Windows many deaths left none, and the app said only "exit code
-1073741819" (hiddify-app#2517):
- a native crash on a DLL's own thread (cronet, wintun), which Go's exception
  handler does not see: Windows ends the process and records an Application
  Error event, with the faulting module, the exception code and the process id;
- a Windows exception in C code on a Go thread, which Go does report, as
  "Exception 0xc0000005 ...", a line the app did not read as a crash;
- another program ending the process, which shows in the exit code only.

The crash headline now reads Go's Exception line. Without Go output, on Windows,
the reason is the Application Error event of that process (read with wevtutil,
by position, so the system's language does not matter), or what the exit code
means (access violation, fail-fast, stack overflow, a DLL not found, ...)._

* Fix(ios): the packet tunnel ends when its core stops by itself. 
  _The packet tunnel sets the core up and, when iOS starts it (on demand, the
Settings switch), starts it too, but never looked at it again: a core that
stopped by itself (a start, stop or reload that failed or panicked) was seen
only by the app, on the core's status stream. With the app closed the tunnel
stayed up, taking the device's traffic with no core behind it.

The tunnel now listens to the core (hiddify-core 33f98b6,
MobileSetCoreStoppedListener) and ends with the core's reason as its error,
which iOS shows; the listener is removed before the tunnel closes the core
itself. Needs a hiddify-core build that has 33f98b6._

* Fix(android): the VPN service goes down when its core stops by itself. 
  _The service sets the core up and, when the system or the tile starts it, starts
it too, but it never looked at the core again: when the core stopped by itself
(a start, stop or reload that failed or panicked), only the app saw it on the
core's status stream, and the app stops the service then (681668da). With the
app closed, the service stayed up, its TUN taking the device's traffic with no
core behind it, until the app was opened.

The service now listens to the core (hiddify-core 33f98b6,
Mobile.setCoreStoppedListener): a stop of a started core takes the service
down through its teardown, with the core's reason as the alert. The listener is
removed before the service closes the core itself. Needs a hiddify-core build
that has 33f98b6._

* Fix(android): backups leave out the core's gRPC keys. 
  _Auto Backup was on with no rules, so a cloud backup and a transfer to a new
device carried the app's gRPC client certificate and private key (files/grpc)
and the core's server certificate and private key (its settings store,
data/AppSettings.db). Both are this device's own credentials for the
connection between the app and its core.

Backup rules (Android 11 and below) and data extraction rules (12 and later)
leave them out; the device a backup is restored to makes its own._

* Fix(stats): the stats stream is opened again when its connection drops. 
  _7bdb5e86 tied the proxy list's stream to its channel: it is opened again
when it ends. The stats stream got only the watch of the core restart signal,
so when gRPC ended it without a new setup (the app suspended, the Mac asleep)
the speeds and totals stayed frozen until the next connect, and a failed event
showed zeros. It now keeps the last numbers on a failed event and is opened
again when it ends, waiting longer while it keeps failing, as the proxy list
does._

* Fix(profile): a subscription's long update interval no longer breaks its slider. 
  _dc6db526 made the parser accept any positive whole number of hours in
profile-update-interval. The profile page's slider ends at 96 hours, and an
interval past that (a week, 168, is common) is a value past the slider's end,
which fails its assertion; the value is valid, the slider's fixed end was the
wrong assumption. It now reaches at least the interval it shows.

A number of hours past what a Duration holds overflowed into a wrong, even
negative, interval: the parser holds it to a year._

* Fix(ui): the last CurvedAnimations made in build are gone. 
  _c2c5b8de stopped the CurvedAnimation leak in flutter_animate and two
AnimatedSwitcher builders. Three more sites made one on every build: the
crash report's step marks and the trace session's step numbers (switcher
transition builders), and the rule page's error shake, where useAnimation
rebuilds on every frame of the shake, so it made one per frame. A
CurvedAnimation listens to its parent until it is disposed, so each one stayed
for the life of that animation.

The transitions drive the animation with a CurveTween, which listens only while
it is listened to, and the shake's animation is made once per controller._

* Fix(ios): a working directory move that failed is finished at the next start. 
  _90c58e7b moves the working directory out of Library/Caches once, when the new
one does not exist yet, and then creates the new one in any case. When the move
failed (the app and the packet tunnel moving it at the same time, a file in
use), the new empty directory stopped every later attempt, and the profiles'
configs stayed in Library/Caches, where iOS deletes them when storage runs low:
the loss the move was for.

What the old directory still holds is now moved item by item, into existing
folders too, on every start until it is empty, and the old directory is then
removed._

* Fix(vpn): a VPN service that stops answering has its engine stopped too. 
  _The app watches the VPN service on Windows and Linux and, after two status
requests that got no answer, reported the VPN as stopped and stopped following
the service. It did not stop the engine: a service that was only hung kept its
TUN routing the traffic while the app said it was disconnected, and the next
connect raced it. With hiddify-core 869ffc1 the service answers its status
even during a reload, so no answer means it is gone or hung, and the app now
also asks it to stop its engine (best effort) before it reports the loss._

* Fix(macos): a crashed core is reported with its reason, and started again at the next setup. 
  _39f78fe0 reports why the core's process ended through onCoreProcessExited, but
the macOS core did not implement it: a proxy-mode connection whose core
crashed ended as a plain Disconnected, and only because the foreground status
stream happened to error, which it took for a stop of the core. That stream
was then not listened to again, so a channel that only reconnected also read as
a stop, and later statuses were lost.

After three crashes in a minute, or a restart that failed, the desktop core
gave up on the process for good, saying it would be reached after the next
setup; on macOS the next setup returned at once, so every call failed until
the app was relaunched.

- The macOS core reports a crash in proxy mode as a failed connection with the
  crash's reason; the foreground stream's end is no longer a stop, and it is
  listened to again.
- A core process given up on is started again by the next setup.
- The engine's exit handler checks again, after reading the crash reason,
  that the engine it forgets is still the one that exited.
- A crash file older than the process is an earlier run's, not its reason._

* Fix(connection): a desktop proxy-mode start that fails after its answer is a failed connect. 
  _The core answers Start as soon as it has queued the start, and a start that
fails afterwards (its port still in use at login, a config the engine refuses)
is reported only on its status stream. In proxy mode on Windows, Linux and
macOS the app took the answer for the outcome and published Started: the
connect worked with no core behind it, the startup retry of 2f35d405 never saw
the failure, and no dialog said why.

startAndConfirm listens to the core's status stream before it starts, and
returns the status that ends the start (STOPPED with the reason, or the core
up); the proxy-mode and elevated-TUN starts use it, so their failures throw
like any other failed start._

* Fix(android): the quick settings tile no longer runs before the first unlock. 
  _The tile was declared directBootAware (copied with the tile from sing-box's
app, which keeps its settings in device-protected storage). This app keeps its
settings, profiles and core files in credential-encrypted storage only, which
does not exist before the first unlock after a boot: the tile, bound by the
system then, read the service mode from the settings when it connected, and
SharedPreferences throws there ("not available until after user is
unlocked"), which ended the app's process. Nothing the tile starts can work
before that unlock, so it is no longer direct boot aware: the system binds it
once the user unlocked._

* Fix(android): each start of the service says whether it starts the core. 
  _Who starts the core, the app over gRPC or the service itself, was a persisted
setting: the app cleared it before its start, and every other entry point had
to set it. Two of them forgot (always-on in d55e0c54, the shortcut in
2ab0d580), and the service came up without a core, on "Connecting". The
setting was also read late, after the setup, where a start from another entry
point could have changed it in between.

The decision now travels with the start: the app's start intent says no, the
tile, the shortcut and the boot receiver say yes, and a start without the extra
is the system's (always-on, a restart), with no app to start the core, so the
service starts it. A reload does what its start did._

* Fix(android): the notification talks to the core in the mode the service set it up. 
  _Whether the core's server speaks mTLS was decided twice from the presence of
the client identity file: once when the service set the server up, and again
on every client the notification built. When the file appeared in between
(the app writes its identity before its own setup, while a service started by
the tile or always-on already ran a plain server), the notification's client
spoke TLS to a plaintext server. 72d9569f moved the client's construction into
the retry loop, which stopped the crash on the missing server certificate but
left the client failing every few seconds, rebuilding its keys each time.

The service passes the mode it set the server up with to the notification,
and the client is built for that mode: with mTLS the server certificate is
there, and without it none is needed._

* Fix(macos): a failed native stop no longer leaves the app on Disconnecting. 
  _stop() set _stoppingVPN and published Stopping, and only then entered the
try/finally that clears the flag; the native stop it called in between is
specified to throw on a failed stop. A failure there left _stoppingVPN set for
good, so every later connected state of the VPN was shown as Disconnecting, and
taps on the button were ignored. Everything after Stopping is inside the try
now.

681668da stops the service of a core that failed with unawaited(core.stop()),
outside the error handling of HiddifyCoreService.stop: a stop that threw became
an unhandled error, recorded as an app crash. Its error is now only logged,
and the core's failure stays the status._

* Fix(android): the core's memory budget is a share of the device's RAM. 
  _The core was given ActivityManager.memoryClass as what it may use. That is the
per-app Java heap class, not a budget for native memory, and the core is
native: with the memory limit on, the Go runtime was held to three quarters of
it, about 190 MB on most phones, so the GC ran all the time near it and the
connection lagged (#2521). The core is now given a quarter of the device's RAM.

BoxService also called Libbox.setMemoryLimit before Mobile.setup; the core's
setup and start set the limit again, so the call did nothing. The setting
reaches the core with the start request (hiddify-core e10d8db for starts
without one)._

* Fix(android): a stop waits for the start, and a failed start takes the service down. 
  _Start and stop of the VPN service were not ordered. A stop during Starting did
not cancel the start, which after Mobile.setup still posted Started, could
start the core after the stop had closed it, and started the notification's
polling against a closed server. A failed start (stopAndAlert) only set
Stopped and closed the notification: the core, the TUN descriptor, the network
monitor and the service itself stayed up, and the next stop returned at once
because the status was already Stopped.

The start is now a job the stop cancels and waits for before it closes the
core; the start checks for that after each call into the core and sets
Started on the main thread, where the stop sets Stopping. A stop and a failed
start end in the same teardown, which also tells the app why a start failed.

The network monitor stopped before the core was closed: offline, a DNS query
of the still running core then asked the listener for the default network with
no listener left, and the check in the listener's actor threw, which ended the
actor and the process. The monitor now stops after the core, and such a request
is answered with the error instead of ending the actor._

* Fix(android): the platform channel answers every call, the battery dialog included. 
  _The platform handlers had the same result.runCatching { success(...) } shape
as the method handlers: a failure was swallowed and the call never answered.
The battery optimization request kept its call in a lateinit and opened the
dialog with activity?.startActivityForResult: without an activity, or with no
activity on the ROM that handles the request, the call was never answered,
and the dialog's result could find the lateinit unset.

The answering helper moves to utils/MethodResults.kt and both channels use it.
The battery request answers an error when there is no activity or the dialog
cannot open, and a request left open is answered when the next one comes._

* Fix(android): a failed setup, start or stop answers the app instead of leaving it waiting. 
  _The method channel handlers ran in result.runCatching { ... success(...) },
which swallowed a failure without answering. In setup the failure branch was
onFailure { error(it) }: that is Kotlin's error(), which throws, not
Result.error, and the outer runCatching swallowed that too. A core that could
not be set up therefore left the app awaiting the call for ever, with no error
to show; start and stop had no failure branch at all.

Every handler now answers once: with its value, or with an error when it
throws. The app turns a failed setup into the setup's error message._

* Fix(android): a DNS query the core gives up on no longer keeps its thread. 
  _DnsResolver never calls back for a query cancelled through its
CancellationSignal, so LocalResolver waited forever on every query the core
cancelled or timed out. Each wait holds the core's calling thread; with remote
DNS on local and a stream of failing queries, thousands piled up within minutes
in the background and the process aborted (#2607). The wait now ends with the
core's context._

* Fix(profile): iOS file import shows .conf and .ovpn files. 
  _file_picker turns each extension into a UTI on iOS and drops the ones iOS
only has a dynamic type for, so WireGuard, AWG and OpenVPN files were grayed
out, as they were on Android. The iOS picker now shows all files too; the
import reads the content._

* Feat(report): Report a problem offers 10 minutes of detailed logging first. 
  _Before writing the report, the dialog offers to turn the core's log level
to trace for 10 minutes, with three steps: logging turns on, connect again
and make the problem happen, come back and send. A countdown shows while
it runs, and on return a banner over the description shows the time left
with a Stop button. The level goes back to what it was when the time is
up, when the report is made, or on the next start if the app was closed
meanwhile. The crash report skips the offer._

* Fix(share): the app picked in the share sheet opens in its own task on Android. 
  _After sharing a log to Telegram, the Hiddify icon brought back Telegram's
share screen: the system started it in Hiddify's task. MainActivity adds
FLAG_ACTIVITY_NEW_TASK to the intent inside every chooser it starts.

Fixes #2602_

* Fix(local-proxy): a password set in the dialog can be removed there. 
  _The local proxy dialog's "Set password" turned local-proxy-auth on, but the
password row then offered only Edit, so turning it off again needed the
switch in Settings > Inbound. Editing the password now offers "Remove
password", which stops the local port asking; the secret stays for the
local network's port.

Fixes hiddify/hiddify-app#2597_

* Fix(routing): the domain suffix rule accepts full domains like noon.com. 
  _The validator took only a single top-level suffix such as .com, so noon.com
and .noon.com were rejected although sing-box's domain_suffix accepts them.

Fixes hiddify/hiddify-app#2592_

* Fix(crash-report): the Telegram and email buttons open on Android 11+ 
  _tryLaunch asked canLaunchUrl first, and Android 11+ hides browsers,
Telegram and mail apps from an app without manifest queries, so the
report dialog's links opened nothing. Android and iOS now open the link
directly; launching fails cleanly when no app takes it._

* Fix(profile): Android's file import shows .conf and .ovpn files. 
  _file_picker turns each extension into a MIME type on Android and drops the
ones Android has no type for, so WireGuard, AWG and OpenVPN files were grayed
out. The Android picker now shows all files; the import reads the content.

Fixes #2594_

* Fix(connection): a failed startup connect on desktop is retried. 
  _The startup connect tries three times, but in VPN mode the first failure came back on the status
stream as a failed Disconnected, which cleared startedByUser. The retry then took it for the user
disconnecting and gave up, so the app stayed disconnected until the connect button was pressed.
A failure no longer clears it while the startup connect is being retried; a disconnect by the user
still stops the retries._

* Fix(ci): Windows Store Sync reads and writes the release notes as UTF-8. 
  _On the Windows runner Python's default encoding is cp1252, so reading the
release JSON failed on non-ASCII text. pwsh also decoded gh output with the
console code page, which would have garbled the notes written back._



## v5.9.8 (2026-11-15)

#### Other

* Fix(a11y): screen readers can reach the desktop sidebar. 
  _Every page route draws a modal barrier whose BlockSemantics drops all
semantics painted before it, up to the nearest container. The sidebar
rail is painted before the page in the same Row, so it vanished from
the semantics tree and NVDA could not read any of its items. Give the
pages their own semantics container (flutter/flutter#135656).

Fixes #2097_

* Fix(windows): the app runs the core's console launcher as HiddifyCore.exe. 
  _hiddify-core renames HiddifyCli.exe to HiddifyCore.exe. The app installs whichever one the core
ships, under its own name, because the core's DLL looks for it by that name, and uses
HiddifyCore.exe when it is there. Setup removes a HiddifyCli.exe left by an older version.

Refs hiddify/hiddify-core#176_

* Fix(intro): choosing a language on the first-start screen sets its region. 
  _Only the time-zone guess set the region, so picking Persian left it at Other.
The language now sets its region (Persian keeps Afghanistan), even over the
guess; a region the user picks stays. Picking a region also resets the direct
DNS again.

Fixes #2581_

* Fix(windows): the installer can be set up in Persian, Arabic and Chinese. 
  _Arabic was listed in make_config.yaml but had no line in the Inno script, so it was
dropped; Persian and Chinese were not listed. Farsi and ChineseSimplified are only
unofficial translations in Inno Setup 6.7, so their .isl files are kept in the repo.
English is listed first, as the fallback when Windows' language matches none.

Fixes #2578_

* Fix(vpn): the administrator wait shows again, and no polkit agent reads plainly. 
  _startManaged stops the last connection first, and that stop cleared the
waiting dialog and the administrator choice the connect had just set, so
the dialog never showed while Windows or Linux asked for the password.
The AppImage, without a polkit agent, says to start Hiddify from the
applications menu instead of pkexec's error.

Fixes #2582_

* Merge branch 'main' of https://github.com/hiddify/hiddify-app. 

* Merge pull request #2565 from Hollicsh/main. 
  _Update RU locale_

* Update ru.i18n.json. 

* Fix(windows): the app exits when a setup or the session end asks it to. 
  _A setup run over an open app closes it through the Restart Manager, which sends
WM_ENDSESSION and waits. The app ignored it and stayed in the tray, so the setup
waited until the app was killed, or the user closed it by hand. The app now
exits as from the tray's Exit, and quits anyway after 5 s.

Fixes #2573_

* Fix(ui): nothing animates while the app cannot be seen. 
  _Flutter draws no frame while the app is hidden or in the background,
and what stopped the animations waited for a build: they stopped only
once the app came back. Meanwhile the clock of the endless decoration
went on ticking 20 to 30 times a second, on a phone in the background
and wherever a desktop window was hidden without first losing the
focus.

Whether the app can be seen now changes as soon as the lifecycle does,
and a desktop window hidden in the tray, started hidden or minimized
counts as not seen at once, whatever the engine reports. A window that
gets the focus back counts as seen again, however it came back. While
the app cannot be seen the clock has no timer, tickers are off, and the
proxy card's alternating label and the chain hints stand still.

On a desktop the light also stands still while the window has no focus
by the window's own focus events, not only by the lifecycle: on Windows
the lifecycle does not always report it._

* Fix(connection-button): the light keeps moving, as often as the device affords. 
  _The light round the connect button stopped 10 seconds after each change
and then jumped with the traffic once a second, which looked as if the
app had hung. It now moves for as long as the endless decoration may
run at all: the app seen, the desktop window focused, the battery fine.
The other endless decoration (the chain icons, the badge's shine, the
shimmers) still stops after 10 seconds.

Each frame shows the moment it is drawn at, not the moment the timer
asked for it, so the motion goes on evenly.

The clock every endless decoration shares steps no faster than the
device affords its frames. A frame costs too much when its build or
raster takes most of the interval, or, on a desktop, when the app's CPU
time for it is more than a fifth of the interval: drawing without a
graphics card, putting the window on the screen costs most of a frame
and the frame's timings do not show it. There it steps less often, down
to 10 times a second; a device that keeps up never sees this. The CPU
time helper removed with the CPU guard comes back for it._

* Perf(connection-button): the light is drawn without blurring anything. 
  _Each frame of the connected light drew its rays and flares sharp into
three offscreen layers, blurred them and scaled them back up: most of
what the button cost, with a graphics card and far more without one.

The light, the button's shadow and its bevel are now meshes of
triangles that carry the softness already: each soft stroke is a strip
textured with the cross-section of a blurred stroke, worked out once,
and each glow is rings of corners that shade from one to the next. A
frame of the full light is a few draw calls. It looks the same, within
a third of a step of 255 on average in light and dark.

Measured: 1.7 ms of CPU a frame instead of 3.2 on a Mac with Metal;
18 fps instead of 4 to 6 on an Android emulator without a GPU._

* Fix(tray): the Windows tray menu can be used from the keyboard. 
  _Windows sends keys to a tray menu only when its owner is the foreground
window. tray_manager 0.5 activates the window only when asked, so a menu
opened with Win+B and Shift+F10 left the focus on the taskbar and the
arrow keys closed it.

Fixes #2570_

* Docs(crash report): the diagnostics key comes from the core's CI secret. 
  _docs/diagnostics-encryption.md says to set the hiddify-core DIAGNOSTICS_PUBLIC_KEY secret, which
the core's build links in; dist.sh no longer passes the diagnostics_public_key define, which
nothing has read since the core encrypts reports._

* Feat(crash report): the diagnostics report names the app's commit. 
  _The release builds pass the commit, 7 characters as git abbreviates it, as the commit dart-define;
app-info.json and the report's metadata.json show it as app.commit, "unknown" in a build made
without it._



## v5.9.5 (2026-11-14)

#### Other

* Merge branch 'main' of https://github.com/hiddify/hiddify-app. 

* Merge pull request #2553 from Hollicsh/main. 
  _Update RU locale_

* Update ru.i18n.json. 

* Update ru.i18n.json. 

* Feat(release): the release notes start with a Change Logs section. 
  _prepare_release_notes.py fills it from .github/release_changelog.md and
leaves it out when that file is empty; the app's update dialog reads it._

* Feat(update): the update dialog shows the release's change log. 
  _The "Change Logs" section of the GitHub release notes (also "Changelog",
"What's new", "Highlights" or "تغییرات") is shown under the versions,
as Markdown in a scrolling box, without remote images._

* Fix(connection-button): a light that stops keeps its shape. 
  _Where the button's motion is off (reduce animations, the window
without focus, a connection that has settled), the connected button
showed two flat rings instead of its light. It now keeps the real
light, the same rays, flares and sparks, standing still where it
stopped, and goes on from there when it moves again: the light runs on
a clock of its own that only advances while it moves, so it no longer
jumps to another sky each time. A light that stands still is drawn
once and kept, and is drawn again only when the traffic steps._

* Perf(connection-button): it is rebuilt only when the speeds change. 
  _The button watched the core's whole status for the two speeds its
light follows. The status comes every second and something in it
always changed, so the button was rebuilt every second. It now follows
the download and upload speeds only._

* Perf(stats): the sidebar is rebuilt only when its numbers change. 
  _The core's status comes every second and something in it always
changed (memory, goroutines, connections), so the sidebar's speed and
traffic panel was rebuilt every second. It now follows only the four
numbers it shows._

* Perf(tray): the tray is set only when what it shows changed. 
  _The tray notifier ran at every change of the active proxy, which during
a test is every second, and each run loaded and sent the icon, the
tooltip, the badge and the whole menu to the system again, though they
were the same.

It now watches only the ping it shows, and sets the badge, the icon,
the tooltip and the menu only when they differ from what is shown. An
icon that could not be set is tried again._

* Perf(proxies): the list stays still while keep top picks. 
  _During a pick over hundreds of proxies a row changes every moment: a
ping arrives, a test begins or ends, a flag is found. Each change
popped, cross-faded or shimmered, the card's numbers and bar animated
toward every new value, and the page drew 13 to 20 frames a second for
the whole pick, each about 5 ms of CPU.

While a group is being picked its rows are quiet: values change in
place, nothing pops, fades or loops, and the card's count and bar jump
to their values. The loops that remain run on the shared ambient clock.
The Proxies page now draws about 5 frames a second during a pick, and
the app's CPU there went from 6.5% to 2% (median, on a release-like
build)._

* Feat(crash-report): a short first page, and the report shows what it hides. 
  _The first page was a paragraph nobody reads. It is now one line and the description field.

What keeps the report private is shown where the file is made: while it is built, the card
ticks off "Removing IPs, domains and keys", then "Encrypting logs", and both stay checked once
it is ready. A build without a key says so: the last step turns into an amber "Logs are not
encrypted" warning. The file appears after at least a second, so the steps can be seen.

- The "Report a problem" intro is translated in every language; most only had English.
- The old line under the file about encryption is removed: the steps replace it.

New strings are translated in every language._

* Fix(update): the Android installer no longer hangs on "Starting the installer..." when it fails. 
  _A failure to start the system installer (none on the ROM, a file it could not share), or to
ask whether APKs may be installed, is now answered with an error instead of no answer at all._

* Feat(crash-report): one send page, Telegram recommended, and a local-only way. 
  _Every way of sending made the same zip and asked for the same save; only the last steps
differed, yet each was its own page reached from a list. The dialog now has two pages: what
happened, then the report and where it goes. The zip is built once, on Continue, in a card
at the top. Tiles pick where it goes, Telegram first with a Recommended pill, and only the
steps under them change; a save already done stays done.

- Hiddify uploads on its button, no longer as soon as it is picked.
- GitHub no longer shows a warning.
- Local only replaces Save the file: save the report, or, when it is encrypted, an
  unencrypted copy to look inside.
- The dialog keeps one width: sized by its content, it grew with the file name and changed
  width between pages. The file name is smaller.

New strings are translated in every language; the ones of the old list are removed._

* Fix(ios): profiles no longer stop connecting after iOS frees storage. 
  _The profiles' configs were kept in the app group's Library/Caches, which
iOS empties when storage runs low. Every connect then failed to open the
config and the app stayed on Connecting until it was reinstalled.

The working directory moves to Library/Application Support (out of the
backup, as before); the app and the packet tunnel move the old one there
on first launch. A config that is gone anyway is downloaded again for a
remote profile, and a local one fails with a message instead of hanging.

Fixes #2548_

* Fix(update): a store build never joins the beta channel. 
  _A dev build turned on Beta updates whatever its release, so a dev App Store, Play or
Microsoft Store build carried a channel it cannot use: the store delivers its updates, and
the About page already hides the switch there. Only a build that checks its own updates
joins it now._

* Fix(connection-button): keep the wave moving while connecting takes long. 
  _The connecting, searching and disconnecting looks ran on the ambient
clock, which stops 10 s after its last wake. A start that took longer,
or coming back to home after that, froze the logo half way and the
button looked stuck. Busy looks now move for as long as they last.

Fixes hiddify/hiddify-app#2555_

* Perf(proxies): rows stop shimmering once their test is done. 
  _A row whose flag was only cached from the last run, or that had no IP yet,
shimmered on its own ticker for as long as the page stayed open, even with
its ping in or at rest: about 22 frames a second and a steady slice of a
core while idle. They now shimmer only while the row is still being tested,
and the spinners and shimmers repaint their icon alone, not the row._

* Feat(keep-top): show how many proxies work, fail and are left to test. 
  _While the test runs, the big figure counts the proxies left to test and the
bar fills with the working and failing ones. Beside the figure, a quiet tally
says how many answer and how many do not._

* Feat(connection-check): turn the chain on or off from its row in the sheet. 
  _The chain's row stays while the chain is off, greyed with a switch, and tapping it
toggles the chain. With the chain off the summary no longer waits for a hop._

* Fix(crash-report): offer a desktop core crash as soon as the core is back, not at the next start. 

* Feat(crash-report): reports encrypted by the core, readable where they can be. 
  _Every way of sending (Hiddify, Telegram, email, GitHub) carries the same
hiddify-report-<time>.zip, made and encrypted by the core: the generic part
(metadata.json, goroutines, crash reports, the app's exceptions) is readable,
the config and the logs are in sensitive.encrypted.age, which only the
Hiddify team opens. Save the file offers it encrypted or unencrypted, the only
way the sensitive part leaves the app in the clear.

The key lives in the core, so the app's age code, the cryptography package
and the diagnostics_public_key define in the Makefile and the workflows are
gone; the core answers whether a report is encrypted. The app sends its
exceptions as generic files and the rest as extra files, asks the background
core for its zip unencrypted (it goes inside the encrypted part), no longer
sends the time zone, and reports the window settings' values.

docs/diagnostics-encryption.md has the layout, the key setup and how to open
a report._

* Feat(update): a beta channel; GitHub pre-releases go only to beta users. 
  _A release still marked a pre-release on GitHub was offered to every user, since only a
suffix in the tag made a release a pre-release. Now either does, and only users who turn
on Beta updates (About) get pre-releases. A dev build (a .dev tag or the draft release)
turns it on once per build, so it keeps updating to the next beta._

* Feat(telegram): a livelier channel invite that opens the Telegram app first. 
  _The dialog gets a Telegram-blue header with a floating plane over soft rings and the
channel's handle, then the message and one clear join button.

Joining opens tg:// in the Telegram app and falls back to t.me when no app takes it;
the About page link does the same._



## v5.9.2 (2026-11-13)

#### Other

* Feat(crash-report): report a problem from the app, with every log and the crash itself. 
  _A report can be sent from About and from the Logs page as well as after a crash:
to Hiddify, the Telegram issues bot, email or a GitHub issue, or saved. Each way
shows its steps in order, and the report holds the app log, the core log and its
stderr, the app's own crashes and the core's, the app and connection state and
the settings without secrets.

- After a crash the exception is shown and filled in: the GitHub issue's title
  and log field, the mail body, the Sentry event. App crashes are recorded too:
  Dart errors everywhere, Java/Kotlin crashes, native crashes and ANRs on Android.
- The Telegram link starts hiddify_issues_bot with the platform or Linux distro,
  its version, the build, the package mode, the report type and the language.
- A build with DIAGNOSTICS_PUBLIC_KEY encrypts the report it uploads to Sentry
  with age, so only the private key opens it.
- The Telegram channel is offered after a few days of use, and reduce animations
  stills only the light round the connect button._

* Merge branch 'main' of https://github.com/hiddify/hiddify-app. 

* Docs: animated README demo (MacBook + iPhone) and a script to rebuild it. 
  _docs/readme-demo/make_demo.py builds docs/demo-<lang>.webp from two
recordings of the app (desktop window and phone layout): a MacBook and an
iPhone 6.1" running Hiddify, going from "Tap to connect" through Extra
security to "Connected" with the live-traffic glow. Right-to-left
languages get a mirrored layout. docs/readme-demo/README.md explains how
to record new inputs for each release._

* Fix(update): store copies never update themselves, even built without the release define. 
  _A copy Google Play installed refuses to start the APK installer, and a sandboxed
macOS run counts as the Mac App Store build, which never updates itself nor asks
for root._

* Fix(update): the Android update installs once the user allows it, without downloading again. 
  _Back from the install-unknown-apps settings with the permission given, the
installer starts with the APK already downloaded. Try again reuses it too, and a
verified download left in the cache is not fetched again. A cancelled installer
no longer leaves the dialog stuck on installing._

* Perf(ui): endless animations run 10 seconds, on one clock, and never on a low battery. 
  _While connected, the chain icon on the home card (the extra security shield's orbiting light, the
unblocker's door) and the chain badge's shine each asked for a frame at every screen refresh, and
followed only the system's reduce motion: neither the reduce animations setting nor an unfocused
window stopped them. The app drew 76 frames a second for as long as it stayed connected, a fifth
of a core even on a fast laptop, and on a computer without a graphics card all of it on the CPU.

- Every endless decoration (the connect button's light, the shield's orbit, the door, the badge's
  shine and breathing, the loading shimmers) steps on one shared timer, at the button's rate (30
  fps or less), so they draw in the same frames.
- With reduce animations off, it runs for 10 seconds when it may start (the window gets focus,
  the app comes back, the setting is turned off, the battery recovers) and after each change of
  the connection, then stands still; the button shows the still glow that steps with the traffic.
- It never runs while a desktop window has no focus, with reduce animations on, or with battery
  saver on or the battery at 20% or less on battery power (battery_plus; it adds no permission).
- The CPU guard that turned reduce animations on for good after a costly connect is removed: the
  10 seconds bound the cost instead._

* Fix(crash-report): a report Sentry did not take says so and points to email or Telegram. 
  _On Android, iOS and macOS the report went to the native Sentry SDK, which only queues it and
uploads later, so a rate limit (429), no connection or a failed upload still showed "Report sent".
The report now goes over HTTP from Dart with a client of its own on every platform, and only a 200
counts as sent; a 429, any other status, a network error or a 3 minute timeout shows the toast
that suggests email or Telegram. A zip over Sentry's 20 MB attachment limit, which Sentry dropped
without a word while the event still went, is not sent and shows the same toast.

The report no longer starts the app's Sentry when analytics is off: its own client is closed
right after._

* Fix(home): returning to home no longer flashes a grey box. 
  _The connect button read TickerMode and the ambient motion with `a && b` of two hooks. With home
under another page TickerMode is off, so the second hook was skipped and every hook after it
shifted; each return to home threw "Type mismatch between hooks" and release builds drew a grey
box in place of the page. Both hooks now run on every build._



## v5.9.1 (2026-11-13)

#### Other

* Build: bump hiddify-core to 5.9.1. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-app. 

* Docs: new laptop and phone demo image of Hiddify app 5 in the README. 

* Docs: restore the laptop and phone demo image in the README. 

* Docs: refresh README in all languages. 
  _Rewrite the README (English and every translation) for the current
release: new feature list, fixed download links and file names,
up-to-date install requirements and protocols, new screenshots from
hiddify.com, a per-language tutorials banner linking to hiddify.com,
and a working YouTube badge._

* Fix(i18n): improve the Russian translation and update project.inlang. 
  _Takes the changes from #2527 by Hollicsh: the new keepTop, proxy pin and
crash report strings, the formal "Вы", and a project.inlang that lists the
existing locale files and their real path.

On top of that: the missing comma that made ru.i18n.json invalid, em dashes
kept, one "sleep" term to match the English, "Лучшие $keep", the restingHint
meaning, and "отчёт" spelled one way._

* Merge pull request #2538 from 4n0nymou3/4n0nymou3-patch-1. 

* Update free_configs. 

* Free_configs. 
  _Add Serverless_

* Fix(windows): a launch at login keeps the app in the tray. 
  _The Run key, the Startup folder shortcut and the MSIX startup task can each start the app at
login. A second launch shows the running copy's window, as a launch by hand should, which undid a
silent start. Every autostart entry now passes --autostart, and a launch with it leaves when a
Hiddify window already exists. The Run key's command line is quoted (the path usually has a
space), and an entry an older version wrote, without quotes or --autostart, is rewritten._

* Fix(home): reduce animations stills only the connect button. 
  _The setting turned off every animation in the app. It now stills the connect button alone; the
rest of the app follows the system's reduce motion, as before the setting.

With the setting on, the connected button shows a still glow in place of the light's rays, flares
and sparks: one soft gradient for download and one for upload, sized by the traffic in steps, so
it repaints only when the traffic changes a lot and no timer runs._

* Build: bump hiddify-core. 
  _The VPN service installs over a running one, the UAC prompt shows for a downloaded HiddifyAdmin,
a stopped engine's system proxy is cleared, HiddifyCoreEngine.exe, and WireGuard clients no
longer raise the Windows firewall prompt._

* Feat(desktop): reduce animations when drawing them costs too much CPU. 
  _The light around the connect button is drawn on the CPU where there is no graphics card, and kept
the app at 25% of a VM's CPU while the core used none. For 10 seconds after each connect the app
measures its own CPU time (GetProcessTimes on Windows, getrusage on Linux and macOS); above 10%
of the machine it turns on the reduce animations setting, as the user would in the settings._

* Refactor(windows): the engine is HiddifyCoreEngine.exe beside the app. 
  _It was core\Hiddify.exe, in a subfolder because it had the app's own file name, so taskkill
/im Hiddify.exe ended both. The installer removes the old core folder on upgrade._

* Feat(desktop): the app's core is the library in the app; only proxies run in the engine. 
  _On Windows and Linux the core ran in a process of its own for everything: profiles, settings,
installing the VPN service, the system proxy, and the proxy-mode connection. A VPN runs in the
service, so that process only sat beside it.

The app now loads hiddify-core as a library for its own work, and starts the core's process (the
engine) only for a connection outside the service: proxy mode, or a TUN when the app itself runs
as administrator. The engine gets the connection's settings, and changed settings while it runs;
it ends with the connection. When it stops or crashes the library clears the system proxy it set,
and on quit the app stops it and restores the system proxy it set for the service. macOS keeps
its core process (App Nap).

Tested on Windows 11: at start only the app runs, with the library loaded; VPN mode connects,
disconnects and connects again with no engine; proxy mode starts the engine and sets the system
proxy, and a disconnect ends it with the proxy off; killing the engine while connected leaves the
proxy off and reports the failure._

* Fix(desktop): the window shows the Hiddify logo while the app loads, not a white page. 

* Fix(desktop): startup no longer waits for the system tray. 
  _The tray rebuilds on every connection change, and a connection restored at
startup kept it rebuilding past the 1 s limit: every start logged
"[system tray] error initializing" (a timeout) and showed the window up to
1 s later. The tray now starts alongside, and only its real errors are logged._

* Fix(android): the strip under the bottom bar is the page color, not black. 
  _With 3-button navigation, and with gestures on One UI (Galaxy S25 Ultra),
Android paints a navigation bar background over the bottom of the page in
the window's navigation bar color. Since 2d35bd0e stopped setting that
color the strip was dark or black. The overlay style sets it to the page
background again, as before 5.9.0.

Fixes #2532_

* Fix(linux): the .deb keeps user data on upgrade and removes it only on purge. 
  _dpkg runs postrm with "upgrade" on every update, and the script deleted
~/.local/share/hiddify unconditionally, so each upgrade wiped profiles and
settings. It now deletes user data only on purge, and covers
~/.local/share/app.hiddify.com too, where the app keeps it today.

postinst is safe to repeat: StartupWMClass comes from the packager's
startup_wm_class instead of a sudo sed, and only the launchers the AppImage
wrote (X-AppImage-Name) are removed from users' ~/.local.

Fixes #2535_

* Fix(android): an always-on VPN start runs the core. 
  _Android starts the VPN service by itself for always-on VPN, at boot or
after the process was killed. The service started the core only when the
saved flag said so, and a connect from the app clears it, so the service
came up without the core and the app stayed on Connecting.

Fixes #2534_

* Fix(linux): the RPM requires the tray library by soname, not by Fedora's package name. 
  _openSUSE ships libayatana-appindicator3.so.1 as libayatana-appindicator3-1, so the
explicit libayatana-appindicator-gtk3 requirement left zypper unable to install the
package. rpmbuild already adds the soname requirement, which every distribution resolves.

Fixes #2537_

* Fix(desktop): an unfocused window keeps updating; only the connect button's light stops. 
  _Losing focus on desktop turned off every ticker, so state changes froze mid-transition. TickerMode now stays on there and the endless light around the connect button pauses through ambientMotion. Hidden and paused still stop everything. Also bumps hiddify-core for the Windows console-window and process-name fixes._

* Ci(stores): rebuild the Play bundle with the next version code when Play has seen it. 
  _Play takes a version code once, also from an upload it then did not publish:
re-uploading the 5.9.0 bundle failed with "Version code 50900 has already been
used". Store upload can now build the Play bundle again from the run's commit
(build-android.yml takes a commit, the targets, and generates the code itself),
and the bundle gets the next recorded code._

* Ci(stores): a release to Play as a draft, the Mac upload after a failed iOS one, re-uploads without building. 
  _Play refused to save the 5.9.0 production release unsent: this app's changes
are sent for review automatically, so changesNotSentForReview must not be set.
The release is then a draft on production, neither reviewed nor rolled out.

The Mac App Store upload was skipped because the iOS upload before it failed
(the IPA was uploaded already by the run whose tag could not be recorded);
the two uploads are independent now.

The Play upload is a reusable workflow (google-play.yml), and it and
testflight.yml can take the artifacts of an earlier run: store-upload.yml
uploads a run's builds to the stores again without building them._



## v5.9.0 (2026-11-12)

#### Other

* Merge branch 'main' of https://github.com/hiddify/hiddify-app. 

* Update README.md. 

* Add XRay project to contributors list in README. 

* Update README with compatibility and features. 
  _Added compatibility note for latest Xray-core and sing-box along with a list of supported protocols and features._

* Merge pull request #2524 from 4n0nymou3/4n0nymou3-patch-1. 
  _Fix typos and wording in free_configs; remove 𝕏 from Anonymous profile_

* Free_configs. 
  _fix(profiles): fix typos and wording in free_configs_

* Ci: name each build job after its platform (android-apk, linux-x64, windows-x64, ...) 

* Ci(android): drafts and dev builds to open testing, releases to production unsent. 
  _A draft or a .dev tag goes to Google Play open testing and is sent for review,
replacing a dev build still in review. A release tag goes to production,
saved but not sent for review, or to closed testing while another release is
in review. The upload is a script now (.github/scripts/google_play_upload.py):
the action could not choose what happens to changes in review.

Play takes each version code once, and every build of a version had
pubspec's. As for iOS, the bundle gets one more than the highest code
recorded as an android-build/<code> tag, never less than pubspec's; the APKs
keep pubspec's._

* Style: format the logger, trusted links and preferences utils. 

* Fix(android): the splash goes straight to the first screen, without a blank gap. 
  _Android 12 and later showed the default window background after the system
splash, and the splash was removed over the router's blank loading page. The
launch theme now has the splash as its window background there too, and the
splash stays until the first frame of the real routes (or 5 seconds at most)._

* Feat(proxy): show the sleeping proxies at first, then as the user left them. 
  _The sleeping proxies keep top leaves at rest were always folded away when the
page opened. They are shown at first, and folding or unfolding them is saved._

* Fix(linux): VPN mode without pkexec, and the packages depend on it. 
  _The deb and rpm packages now pull pkexec (pkexec | policykit-1, polkit), so
VPN mode can ask for the administrator password on a minimal desktop. The
AppImage, which starts its service itself, falls back to sudo with the
desktop's password dialog, or passwordless sudo, when pkexec is missing, and
says what to install when neither works, instead of "Bad state: ... exec:
pkexec: executable file not found"._

* Chore(core): bump hiddify-core for VPN mode without pkexec. 

* Feat(android): the Hiddify logo, not a black screen, while the app starts. 
  _Flutter swaps the launch theme for NormalTheme as soon as the activity
starts, and NormalTheme's window was plain black (dark) or white until
Flutter drew its first frame. The app also holds that frame until it has
started, so an Android TV or a slow phone showed a black screen for the
whole engine load. Both themes now show the logo on the app's own
background (the surface of its light or dark color scheme) until the
first frame covers it, and the Android 12 splash uses the same color, so
nothing flashes at the hand-over. pubspec's flutter_native_splash colors
match, for when the splash is generated again._

* Feat(proxy): a pin on the flag of a proxy kept loaded, and call it "Pin proxy" 
  _A proxy the user keeps loaded whatever its ping (keep top) now wears a
pin badge on the top corner of its flag in the proxy list. It is drawn
over the row's fade, in the primary color ringed in the surface color,
so it shows on any flag and on a sleeping row; the reconnecting badge
keeps the bottom corner. The setting in the proxy dialog is named "Pin
proxy", and the sleeping proxies' hint says a long press pins one._

* Fix(profile): adding a profile that is already there selects it. 
  _Adding a subscription whose URL was already saved (a link, a QR code,
the clipboard or the manual form) only updated that profile and left
another one active, so nothing seemed to happen. Adding it now makes it
the active profile, as adding a new one does, before the update, which
may fail on a server that is down. Updating a profile, by hand or in the
background, still leaves the active profile as it is.

Tested: the repository tests for a profile added again (selected, also
when its update fails; not selected by an update; the active one left
alone) fail without the change and pass with it._

* Fix(keep-top): keep the filter and card after choosing All; say asleep, not paused. 
  _A profile of 20 proxies or fewer lost its keep-top card and filter button once
the user chose All, so there was no way back to Working or a count. They now
show whenever keep top was chosen by the user or the subscription.

Paused proxies are now asleep: a moon replaces the pause icon, a sun the wake
button, and the English and Persian texts follow._

* Chore(core): bump hiddify-core for the WireGuard close and idle UDP fixes. 

* Chore(core): bump hiddify-core for the replace forks on their upstreams. 

* Fix(android): no Go memory limit by default outside iOS (#2521) 
  _Since the core was given the device's memory, the default "Memory
limit" held the Go runtime to 3/4 of the Java heap class on Android
(about 192 MB on a flagship). Near it the GC runs all the time and the
connection lags, messengers most, with nothing in the logs. Only the
iOS Network Extension needs the limit; the default is now off on every
other platform, on the Flutter side and on the Android service's own
read of the setting. A choice the user made is kept._

* Fix(desktop): show why the core crashed, not only its exit code. 
  _When the core process exits unexpectedly, read its Go crash output
(<working dir>/data/stderr<mode>.log, or stderr before it is set up) and
add the panic or fatal error line to the message (#2517). The file is
read before the restart moves it into the crash reports.

Bumps hiddify-core for the crash output on Windows._

* Fix(i18n): a flag for every language added since the language flags. 
  _Amharic, Azerbaijani, Belarusian, Bengali, German, Hindi, Armenian,
Italian, Kazakh, Korean, Kyrgyz, Burmese, Dutch, Pashto, Tajik, Turkmen,
Ukrainian, Urdu and Uzbek had no flag in the language picker._

* Test(proxy-info): run the dialog without an active profile. 
  _The dialog reads the active profile for its keep-loaded switch, which
opened the database in the test and left a timer pending._

* Merge remote-tracking branch 'hiddify-app/main' into feat/crash-report-send-options. 

* Merge pull request #2515 from Hiddify-Official/feat/language-flags. 
  _feat(settings): show a flag before every language_

* Feat(settings): show a flag before every language. 
  _Only Persian had a flag in the language picker, after its name. Every
language now shows its country's flag, from the bundled circle_flags SVGs
so it is sharp and the same on every platform; Persian keeps the lion and
sun. In the setting pickers the picture (the language's flag, a region's
flag) now comes before the option's name instead of at the row's end._

* Merge pull request #2510 from Hiddify-Official/fix/add-profile-buttons-overflow. 
  _fix(profile): let the add buttons grow instead of overflowing_

* Fix(profile): let the add buttons grow instead of overflowing. 
  _The four add buttons were squares of a fixed height, so a language with
taller letters, such as Chinese, overflowed them by a few pixels. They now
have a minimum height and grow together.

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
(cherry picked from commit 3f09ba246cc6d31f104030499d594fefa31af3ce)_

* Merge pull request #2508 from Hiddify-Official/feat/more-languages. 
  _feat(i18n): add 19 languages_

* Fix(i18n): address the user as tu throughout the Italian translation. 
  _Confirmation questions were in the impersonal infinitive and one warning used
the formal form of the verb. They now speak to the user as tu, like the rest
of the file._

* Feat(i18n): add Dutch (nl) 
  _Dutch translation of every string, with Hiddify kept as a name, and the
language listed under its own name in the language picker._

* Feat(i18n): add Italian (it) 
  _Italian translation of every string, with Hiddify kept as a name, and the
language listed under its own name in the language picker.

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
(cherry picked from commit 804b6d5c0c4df6b2286fc9a9ea8e3cb391d15bb3)_

* Feat(i18n): add German (de) 
  _German translation of every string, with Hiddify kept as a name, and the
language listed under its own name in the language picker.

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
(cherry picked from commit a8a6ded0a9869bd9c682a4edbbc1e73c0d436b2f)_

* Feat(i18n): add Hindi (hi) 
  _Hindi translation of every string, with Hiddify kept as a name, and the
language listed under its own name in the language picker.

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
(cherry picked from commit 6bb005ee8bccd0240701b10ff11b4a316e941e26)_

* Feat(i18n): add Ukrainian (uk) 
  _Ukrainian translation of every string, with Hiddify kept as a name, and the
language listed under its own name in the language picker.

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
(cherry picked from commit 7113b183660253ef6c0516485188afbeb5f41001)_

* Feat(i18n): add Armenian (hy) 
  _Armenian translation of every string, with Hiddify kept as a name, and the
language listed under its own name in the language picker.

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
(cherry picked from commit 864aea97244bfcf3da26b9760ee38d1c3ab02632)_

* Feat(i18n): add Tajik (tg) 
  _Tajik translation of every string, with Hiddify kept as a name, and the
language listed under its own name in the language picker.

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
(cherry picked from commit 538efea30f6f7586ebe7893f198a2898858c22ee)_

* Feat(i18n): add Kyrgyz (ky) 
  _Kyrgyz translation of every string, with Hiddify kept as a name, and the
language listed under its own name in the language picker.

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
(cherry picked from commit 22300d6320faaa4402c53a3059c0b205b198414a)_

* Feat(i18n): add Burmese (my) 
  _Burmese translation of every string, with Hiddify kept as a name, and the
language listed under its own name in the language picker.

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
(cherry picked from commit 079c81743d4dd3f0a3dfd919e1c17f6e19f03bb7)_

* Feat(i18n): add Kazakh (kk) 
  _Kazakh translation of every string, with Hiddify kept as a name, and the
language listed under its own name in the language picker.

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
(cherry picked from commit 6bf9b40d537cb77e864afd83f3c3453db802dc71)_

* Feat(i18n): add Azerbaijani (az) 
  _Azerbaijani translation of every string, with Hiddify kept as a name, and the
language listed under its own name in the language picker.

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
(cherry picked from commit c20cc48b91a68b6bac085b5d5062070ec6608180)_

* Feat(i18n): add Uzbek (uz) 
  _Uzbek translation of every string, with Hiddify kept as a name, and the
language listed under its own name in the language picker.

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
(cherry picked from commit 6d141bd17e452fc1a99b4d4dfede0ae9a2b0ffd3)_

* Feat(i18n): add Bengali (bn) 
  _Bengali translation of every string, with Hiddify kept as a name, and the
language listed under its own name in the language picker.

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
(cherry picked from commit d3aec4bd105ed8799a060531619cc1f64559cc67)_

* Feat(i18n): add Pashto (ps) 
  _Pashto translation of every string, with Hiddify kept as a name, and the
language listed under its own name in the language picker.

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
(cherry picked from commit b9a142a332bc4f08ef4792915ac4f9429b61411b)_

* Feat(i18n): add Urdu (ur) 
  _Urdu translation of every string, with Hiddify kept as a name, and the
language listed under its own name in the language picker.

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
(cherry picked from commit 88cb89700b5cf10ff587a84f7d9e8afe5e0d4120)_

* Feat(i18n): add Amharic (am) 
  _Amharic translation of every string, with Hiddify kept as a name, and the
language listed under its own name in the language picker.

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
(cherry picked from commit 25f43700160a559cc975557306516f3625dd297e)_

* Feat(i18n): add Belarusian (be) 
  _Belarusian translation of every string, with Hiddify kept as a name, and the
language listed under its own name in the language picker.

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
(cherry picked from commit 95e27a78f994131c4ecdb39d286fe36f0814488e)_

* Fix(i18n): show Flutter's own texts in English for languages it lacks. 
  _Material widgets failed to build in a language Flutter has no texts for,
such as Turkmen. The delegates now fall back to English for those texts.

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
(cherry picked from commit ce1eb9f611be60231964f0a9cdb2b3732344a426)_

* Feat(i18n): add Turkmen (tk) 
  _Turkmen translation of every string, with Hiddify kept as a name, and the
language listed under its own name in the language picker.

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
(cherry picked from commit 9d9158d02617049025815b13ed704657bee3245f)_

* Feat(i18n): add Korean (ko) 
  _Korean translation of every string, with Hiddify kept as a name, and the
language listed under its own name in the language picker.

Co-Authored-By: Claude Fable 5.1 <noreply@anthropic.com>
(cherry picked from commit 070e207d5e76ae9a2dfc06296575ec7028a83015)_

* Merge pull request #2509 from Hiddify-Official/fix/complete-older-translations. 
  _fix(i18n): complete the missing translations of nine languages_

* Fix(i18n): update an outdated message and drop stale keys in the older locales. 
  _The VPN mode waiting message no longer matched the English text and lacked the
Hiddify name, and the Russian update message ended its link with a full stop.
Keys that the English file no longer has are removed._

* Feat(i18n): complete the Traditional Chinese translation. 
  _Translate the strings the Traditional Chinese locale was missing, so that none of them
shows in English. Existing translations are unchanged._

* Feat(i18n): complete the Simplified Chinese translation. 
  _Translate the strings the Simplified Chinese locale was missing, so that none of them
shows in English. Existing translations are unchanged._

* Feat(i18n): complete the Turkish translation. 
  _Translate the strings the Turkish locale was missing, so that none of them
shows in English. Existing translations are unchanged._

* Feat(i18n): complete the Russian translation. 
  _Translate the strings the Russian locale was missing, so that none of them
shows in English. Existing translations are unchanged._

* Feat(i18n): complete the Brazilian Portuguese translation. 
  _Translate the strings the Brazilian Portuguese locale was missing, so that none of them
shows in English. Existing translations are unchanged._

* Feat(i18n): complete the Indonesian translation. 
  _Translate the strings the Indonesian locale was missing, so that none of them
shows in English. Existing translations are unchanged._

* Feat(i18n): complete the French translation. 
  _Translate the strings the French locale was missing, so that none of them
shows in English. Existing translations are unchanged._

* Feat(i18n): complete the Spanish translation. 
  _Translate the strings the Spanish locale was missing, so that none of them
shows in English. Existing translations are unchanged._

* Feat(i18n): complete the Arabic translation. 
  _Translate the strings the Arabic locale was missing, so that none of them
shows in English. Existing translations are unchanged._

* Merge pull request #2511 from Hiddify-Official/fix/intro-slogan-wrap. 
  _fix(intro): wrap the slogan instead of cutting it with an ellipsis_

* Fix(intro): wrap the slogan instead of cutting it with an ellipsis. 
  _In most languages the slogan is longer than a phone is wide, and it was cut
with an ellipsis after one line. It now wraps and is centered._

* Merge pull request #2514 from Hiddify-Official/fix/home-no-overscroll. 
  _fix(home): keep the home page still under the finger_

* Fix(home): keep the home page still under the finger. 
  _Dragging the home page moved the profile tile and the connect button: the
page bounced on iOS and stretched on Android although it fits the screen.
Use clamping physics and no overscroll indicator, so it moves only when it
does not fit (a small screen or a large font)._

* Merge pull request #2504 from Hiddify-Official/fix/quick-settings-translations. 
  _fix(settings): translate the quick settings chain toggles_

* Fix(settings): translate the quick settings chain toggles. 
  _The Extra security and Proxy unblocker rows of the quick settings, their
Off label and the Router mode label existed only in English and Persian,
so the other nine languages showed them in English._

* Merge pull request #2505 from Hiddify-Official/feat/compact-share-sheet. 
  _feat(profile): fit the share dialog on a phone screen without scrolling_

* Feat(profile): fit the share dialog on a phone screen without scrolling. 
  _Close moves to an X in the header, the configuration's copy, share and
save become icon buttons on its heading row, and the QR code shrinks on
short screens._

* Merge pull request #2513 from Hiddify-Official/fix/menu-in-nested-overlay. 
  _fix(ui): open menus above the home bottom bar when they don't fit below_

* Fix(ui): open menus above the home page's bottom bar when they do not fit below. 
  _Since afd915c9 the status and navigation bars are reported to MenuAnchor
as display features in screen coordinates. A page of the home shell has
its own overlay, ending above the bottom navigation, so the navigation
bar fell below that overlay and the area it left looked taller than the
page: the balance strategy menu opened downward and was cut off by the
bottom navigation. Measure the bars against the menu's overlay when the
menu opens instead._

* Chore(core): bump hiddify-core for keep top in the monitor and parked outbounds. 

* Feat(keep-top): run the 5 fastest by default, explain the paused ones. 
  _Keep top now applies to every profile: the user's choice, else the
subscription's keep-top header, else the 5 fastest. The user changes it
from the card at the end of the proxy list; no dialog is shown on import.

The card says in plain words why the other proxies are paused, and with
regions chosen, when proxies of other regions answered faster, with a
button to keep any region. A proxy can be kept loaded from its details,
whatever its ping.

The home card no longer shows a speed cached from an earlier run, and a
fresh result fades back to the gauge 20 seconds after its test ends._

* Fix(android): the service goes to the foreground as soon as it is started. 
  _A start that arrived while a stop was still closing the core returned
without calling startForeground, and the stop's stopSelf() then crashed
the app with "Context.startForegroundService() did not then call
Service.startForeground()". A normal start called it only after the core
library was loaded on a background thread, which can miss Android's
deadline on a slow or busy device.

onStartCommand now calls startForeground itself, on the main thread,
before anything else. A foreground start that Android refuses from the
boot receiver, the tile or the shortcut is logged instead of crashing.

Refs #2500_

* Ci: split the build workflow into per-platform workflows and shared actions. 
  _build.yml was one 950-line matrix job with a condition on nearly every step.
It is now the orchestrator: codegen, test, one reusable workflow per platform
(build-android/linux/windows/macos/ios.yml), then the publishing jobs and
testflight.yml. The steps they share are composite actions: setup-flutter
(Flutter SDK and version, make install-deps and prepare), apple-signing,
publish-release (used by the version and the draft release) and
ios-next-build-number, which now reads pubspec.yaml itself.

Faster runs:
- build_runner and slang run once, in the codegen job; the tests and every
  build download the generated code and run make with SKIP_CODEGEN=1.
- The builds run next to the tests instead of after them. Publishing waits
  for the tests and every build.
- The Mac App Store job is not started when nothing is signed.
- Artifacts are uploaded uncompressed; the draft release no longer clones
  the full history.
- No Gradle cache: restoring its 5 GB took 65-185 s of every Android build.
- prune-caches removes every cache the run did not use.

Fixes:
- Setup.exe and the MSIX are packaged in separate steps: one PowerShell step
  reported only the last make, which hid a failed Setup.exe build.
- A missing Play bundle no longer stops the GitHub release; Google Play is
  its own job.
- winget.yml used winget-releaser@2, a ref that does not exist.

Hardening: secrets reach scripts through env instead of being pasted into
them, third-party actions are pinned to commits and updated by Dependabot,
every job has a timeout and its own permissions (except release, which keeps
the caller's grant because of the 403 on v5.2.0)._

* Feat(crash-report): send the report to Hiddify, by email or on Telegram. 
  _The dialog after a crash had one button, which opened the share sheet (a save dialog on desktop)
and left the user to find where to send the zip. It now offers:

- Send to Hiddify: the app uploads the zip to Sentry, as the attachment of one event. The user
  asked for this report, so it goes with analytics off too: Sentry is started for the event and
  closed again. A build without a DSN does not show the option.
- Send by email, to bug@hiddify.com, and Send on Telegram, to t.me/hiddify_board. Neither link can
  carry a file, so the user attaches it: a phone opens the share sheet with the destination in
  the text (and the mail address in the clipboard); a desktop saves the zip, then opens the mail
  app or the group.

The logs page's diagnostics report still saves or shares the zip._

* Ci(ios): keep only the newest ios-build tag after each upload run. 
  _Only the highest ios-build/<version>/<build> tag decides the next iOS
build number, so after every draft or release run that uploads, remove
the others._

* Feat(release): one install.sh for macOS and Linux that verifies the download. 
  _Replaces the Linux all-in-one tarballs (Hiddify-Linux-<cpu>.tar.gz and their install.sh) with an
installer attached to each release:

    bash <(curl -fsSL https://github.com/hiddify/hiddify-app/releases/download/<tag>/install.sh)

CI fills the template linux/packaging/install.sh with the tag and the SHA-256 of each file it can
install (.github/scripts/make_installer.sh). The installer finds the system and the CPU, offers
only the formats this system can install and the release has (asking only when there is more than
one), downloads that file and refuses it when its SHA-256 differs.

- macOS: Hiddify.app from the disk image into /Applications, without the quarantine flag; a
  running Hiddify is asked to quit first.
- Debian/Ubuntu: the .deb or the AppImage; Fedora/RHEL/openSUSE: the .rpm or the AppImage; other
  systems: the AppImage in ~/.local/bin, with FUSE, GTK 3 and the tray library it needs.

The AppImage files are now Hiddify-Linux-<cpu>.AppImage and Hiddify-Linux-<cpu>.AppImage.tar.gz,
and the in-app updater looks for the new name. The release table shows Windows and Android first,
then the installer command in a copyable block, and Linux x64 and Linux ARM64 in rows of their own._

* Fix(ci): record the iOS build numbers in tags instead of asking Apple. 
  _With an Apple ID no tool on the GitHub runners can list a version's
builds: altool --build-status takes only an upload's delivery ID in every
Xcode the runner has, and Transporter is not installed. The TestFlight
job now tags every build number App Store Connect took as
ios-build/<version>/<build>, including a number it refused as already
uploaded, and the next iOS build of that version takes one more than the
highest tag._

* Fix(ci): read the iOS uploads with Transporter to find the next build number. 
  _Since Xcode 26.6, altool --build-status only takes the delivery ID of an
upload, so it can no longer tell whether a build number of a version is
taken. Transporter's statusAll mode still lists every upload of the app
with an Apple ID and an app-specific password. Move the lookup into the
ios-next-build-number action and add a workflow that only runs it, to see
the next number and Transporter's reply without building._

* Ci(release): update the draft release even when one platform build fails. 
  _update-draft required every matrix build to succeed, so one failed
platform (e.g. iOS) left the draft release stale. It now publishes the
platforms that built, refuses to replace the draft when nothing built,
and virustotal-draft follows update-draft's own result._

* Fix(ci): find the next iOS build number with the Apple ID login. 
  _The App Store Connect API key was rejected (HTTP 401), so the iOS build
stopped before building. Ask altool, signed in with APPLE_UPLOAD_APPLE_ID
and APPLE_UPLOAD_APP_PASSWORD like the TestFlight upload, for each build
number of the version from pubspec's upward and take the first one App
Store Connect does not have. The app's numeric ID comes from the public
store lookup of its bundle ID._

* Feat(desktop): VPN mode by default, with a clear choice when it needs administrator permission. 
  _VPN mode is now the default service mode on every platform. On Windows, Linux
and macOS outside the App Store, the first VPN connect asks for administrator
permission; the dialog before that prompt now offers both modes side by side,
in plain words: VPN mode (all apps, needs admin once, recommended) and system
proxy (browsers and most apps, no admin). Each has a help button with a full
explanation. Picking system proxy saves it as the mode and goes on with the
same connect.

While the system prompt is up, a waiting dialog shows the step to take there
(click Yes on Windows, enter the password on macOS and Linux). Back, or
refusing or dismissing that prompt, returns to the choice instead of an error:
the core's permission-denied result, pkexec's dismissal and Stop now raise
AdminPermissionRefused. The waiting dialog appears in VPN mode only._

* Feat(release): enhance asset catalog with badge color and logo support. 

* Fix(db): recover from a database that can not be opened (#2078) 
  _The v4 to v5 migration renamed test_url onto profile_override even when an
older app had lowered the version of a database that already had it, so the
upgrade failed with "duplicate column name: profile_override". It now checks
each column first, like the other steps, and a test lowers a current database
to every older version and upgrades it again.

Any database error at startup now shows a prompt with the error and a Wipe
data button, instead of a black window. Wiping reads the profile and per-app
proxy rows from the old file without migrating it, keeps a copy as
db.broken.sqlite, and adds them back to a fresh database under the same ids,
so remote and local profiles find their configs again. Configs without a
readable row come back as local profiles. The newer-version prompt wipes the
same way._

* Fix(profile): update debug log message when adding a remote profile. 

* Feat(share): send a profile's subscription link from a phone to a TV. 
  _The Share profile dialog on Android and iOS phones gets a Send to TV button. It
scans the code the TV shows in its add profile sheet and posts the link to that
page, where the TV user imports it. Only a code shaped like the TV's (a local
address, a port and a 6 digit path) is ever sent to, so other codes never count
against the TV's lock. The scanner can now show a hint under the camera view._

* Fix(profile): fix free config issue on TV screens to improve layout. 

* Fix(qr): scanning a QR code from an image no longer crashes on Android 10+ 
  _file_picker compressed the picked image into the public Pictures folder, which the app may not
write to. The image is now read as it is._

* Fix(android): the app no longer crashes when Android starts it without its Application class. 
  _For an Auto Backup or a restore, Android runs the process with the plain android.app.Application,
so Application.application and the Go context were never set. Every component now sets them up
first._

* Fix(android): listing installed apps no longer crashes when an app disappears during the scan. 
  _Moves from the VB10 fork of installed_apps 1.5.2 to installed_apps 2.2.1, which reads every
app's details in one pass and reports errors instead of crashing its worker thread._

* Fix(android): the notification no longer crashes when it starts before the core's certificate exists. 

* Feat(build): add script to determine next iOS build number for App Store Connect. 

* Chore(deps): update tray_manager to 0.5.3. 
  _Same API, no Flutter or Dart change. On Windows the tray icon comes back
after the PC wakes from sleep and after Explorer restarts, replaced icon
handles are freed, and the plugin registers only once. 0.6 and later
need a newer Flutter and Dart than the project uses._

* Fix(profile): invalid subscription-userinfo values no longer reject the profile. 
  _A NaN or infinite value threw in toInt(), and an expiry beyond what
DateTime holds threw in fromMillisecondsSinceEpoch, so a valid
subscription failed to import over its traffic header. NaN, infinite
and negative values now count as unreadable: an unreadable total is
unlimited, an unreadable upload or download leaves the traffic info out,
and an expiry past infiniteTimeThreshold means no expiry.

Based on #2470, which dropped the whole traffic info in these cases._

* Fix(android): the Quick toggle shortcut starts the core, not only the service. 
  _The app clears startCoreAfterStartingService because it starts the core
over gRPC itself. The home screen shortcut never set it back, so after
any in-app connect a tap only set up the service: it reported Started
and showed "Connected" while no tunnel ran. The shortcut now sets the
flag before starting, like the Quick Settings tile and the boot receiver.

Closes #2445_

* Fix(windows): keep a silent start hidden when the window was maximized. 
  _With "Start minimized" on, startup still restored the saved maximized
state, and maximizing a hidden window on Windows shows it, so the app
opened in full instead of staying in the tray. The maximized state now
waits until the window is first shown from the tray.

Closes #2459_

* Fix(settings): remove "Use xray-core when possible" completely. 
  _The switch was already hidden and forced off; now the preference, the
config field sent to the core and its translations are gone. A
preferences migration drops the value older versions stored, so an
in-place update keeps no trace of it. Old settings backups that still
carry the key import fine: unknown keys are skipped.

Closes #2462_

* Fix(ios): add CoreTelephony framework to multiple build configurations. 

* Fix(android): one gRPC certificate per process, low-memory mode on low-RAM TVs. 
  _On a first run the VPN service's core could make a second server
certificate, and the app, which pins the first, failed to reach it with
"self signed certificate" (#2473). The core now keeps one per process.

The core is also given the device's memory: the "Memory limit" setting
now holds the Go runtime to three quarters of what an app may use here,
and a low-RAM device (isLowRamDevice, or under 2.5 GiB as 2 GB TV boxes
report) relays in sing's low-memory way.

Fixes #2473_

* Fix(linux): show the real error when pkexec exits 127. 
  _pkexec exits 127 both when authorization fails and when the program could
not run, so every 127 was reported as a refused admin prompt and hid the
real error. A 127 with stderr output now shows that output instead.

Refs #2461_

* Fix(connection): retry the startup connect up to three times. 
  _Right after a login autostart the network, the service or the core is often
not ready, and a single failed try left the app disconnected with a red
button. Restoring the previous connection now tries three times, 3s and 6s
apart, silently; it stops early if the user disconnects or the tunnel comes
up. Only the last failure is reported, and the window is brought to the
front first so the error dialog is seen when the app started in the tray.

Fixes #2482_

* Fix(build): stop AppImage packaging on intermediate failures. 
  _The AppImage recipe went on after a failed step, could repackage a stale
squashfs-root, and deleted the input before the new image existed. It also
took any AppImage under dist/*/, though dist/ keeps a folder per version,
so an older build there stopped the release or was repackaged instead.

Move the post-processing into repackage.sh: it works only in
dist/<pubspec version>/, extracts into a new staging folder, stops at the
first failure, and removes the input only once the rebuilt image and the
portable archive both exist._

* Fix(linux): pass HiddifyCli arguments before field-code filtering. 
  _AppRun dropped CLI arguments that looked like desktop field codes, such as
%u. Dispatch HiddifyCli first, skip an optional --, and keep the
core-service cleanup._

* Fix(linux): register AppImage import links. 
  _The desktop entry written by AppRun named no URI schemes and passed no URL,
so import links did not open Hiddify. Register the schemes the AppImage
declares, forward the link with %u, and escape the AppImage path for the
Exec key._

* Fix(connection): preserve the active connect gate after reset. 
  _A connect that finished after a reset cleared the gate of the newer one and
let a third connect overlap it. Only the call that owns the current
generation clears the gate._

* Fix(update): verify release SHA-256 before installing downloads. 
  _The updater checked only the byte count, so a modified payload of the same
length was installed. Keep GitHub's release-asset digest, refuse an asset
without a valid sha256 digest, and hash the download before installing it;
a mismatch is deleted._

* Feat(proxies): share or edit a single proxy from its details. 
  _The proxy details dialog has Share and Edit for a proxy of the profile
(not for groups or the app's own outbounds).

Share builds a config of that proxy alone, plus any proxy it dials
through, to copy, share as a file, save, or scan as a QR code when it is
small enough. Hiddify imports it like any config. It comes from the
profile as saved, so the app's own settings stay out.

Edit copies the proxy to a new local profile and opens it in the
profile editor, after saying why: a subscription replaces its proxies
on every update, so the proxy is not edited in place.

The proxy is found by its name without the core's numbering, and
proxies of the same name are told apart by port and server. The
generated config's exact tag is used only as a fallback and only when
the port agrees, since the core can renumber tags on a reload.

addLocal now returns the new profile's id.

Closes #2451_

* Feat(profiles): remove inactive subscriptions in one step. 
  _A new action on the profiles page lists every subscription that no
longer works, all checked, each with why: expired (with the date), no
traffic left, or updates failing long enough that the app stopped
updating it on its own (with the date). Unchecked ones are kept, and the
checked ones are deleted with one toast at the end.

Unlimited subscriptions, profiles without subscription info, and local
profiles are never listed. The active profile is deleted last, so the
profile that becomes active is never one still to be deleted.

Closes #2449_

* Fix(a11y): reaching a link with Tab no longer opens it. 
  _Tab was one of the keys that open a link on the welcome screen and in the
WARP and Psiphon license dialogs, and the link opened on key-up. Tab's
key-down moves focus onto the link and its key-up then lands there, so
moving through the screen with the keyboard opened the browser.

Links now open on key-down of Enter, Space or Select only. The settings
input dialog keeps Tab to move from the field to OK.

Closes #2453_

* Fix(android): draw edge-to-edge without setting bar colors. 
  _Android 15 draws apps that target SDK 35 edge-to-edge and Play flags apps
that do not handle it. MainActivity now calls enableEdgeToEdge(), so older
Android versions get the same transparent bars, and the Flutter side sets
only the bar icon brightness instead of the status and navigation bar
colors, which went through the window APIs Android 15 deprecates.

Refs #2471_

* Fix(db): ask before using a database from a newer version. 
  _After a downgrade, drift ran no migration and wrote the older schema
version over the newer one, so the app failed on columns it did not know
(#2464). The database is now refused on open and left untouched, and
startup shows a prompt to download the latest version or delete the
data.

The 6 to 7 step also checks for the pinned column first, so a database
an older release lowered to version 5 upgrades again without a
duplicate column error.

Closes #2464_

* Style: format the logs, connection and phone import files at 120 columns. 

* Ci: leave the Mac App Store build out of the release and the draft. 
  _The App Store pkg and dmg are for TestFlight; a user cannot install them
from a download. Remove them before the release and draft uploads, and
from the release notes' download table. The build still uploads them as
an artifact for the TestFlight job._

* Build(linux): one all-in-one download per CPU. 
  _Hiddify-Linux.tar.gz held both CPUs' packages, twice the size anyone
needs. Make Hiddify-Linux-x64.tar.gz and Hiddify-Linux-arm64.tar.gz
instead, each with that CPU's deb, rpm and AppImage. install.sh knows
which CPU its files are for and names the right download when run on
the other one._

* Fix(update): install the arm64 Linux build on arm64. 
  _The in-app update downloaded the x64 AppImage or deb on any Linux. Pick
the file for the CPU, and on arm64 open the release page when a release
has no arm64 Linux files, rather than install the x64 one._

* Build(linux): one download for both CPUs. 
  _Hiddify-Linux.tar.gz holds the x64 and arm64 deb, rpm and AppImage and an
install.sh that picks the build for the CPU and the package format the
system uses: the deb on Debian and Ubuntu, the rpm on Fedora, RHEL and
openSUSE, else the AppImage in ~/.local/bin. A new job packs it from the
Linux builds before the release and the draft are uploaded._

* Build(linux): arm64 deb, rpm and AppImage. 
  _Build Linux on the native ubuntu-22.04-arm runner too, with the same glibc
baseline as x64. Flutter has no Linux arm64 SDK archive, so that job uses
the SDK checkout its install-deps step makes. Its files are named like the
x64 ones with arm64 in place of x64, and the release notes list them.

fastforge packs an x86_64 AppImage runtime even on arm64, which cannot
run there, so the AppImage is unpacked with unsquashfs instead of running
it, and repacked with the appimagetool for the build machine's CPU. The
Docker image fetches that tool for its own CPU, with the AppImage magic
zeroed so qemu-user can run it in an arm64 build on an x64 host, and
activates fastforge again for the synced Dart SDK._

* Build: retry the core download and fail on an HTTP error. 
  _curl -L piped a GitHub error page into tar, which failed with a message
that did not say the download had failed, and a dropped connection
failed the whole build. Fail on an HTTP error and retry five times._

* Perf(ui): cheaper connect button light and a reduce animations setting. 
  _The light round the connect button blurred four full-resolution layers on
every frame, most of a CPU core on a laptop drawing in software. Draw the
glow at half the screen's resolution, blur it there and scale it up, with
the download's rays and flares sharing one image: 31 ms a frame at full
traffic becomes 17 ms, with no visible change. Once a look has settled
the button draws at 20 fps instead of 30.

Add Reduce animations to the general settings. It sets reduce motion for
the whole app, on top of the system's own: the connect button stays still
and the decorative loops (loading shimmers, the chain badge, the shield's
orbit, the door) stop. Indicators of work in progress keep moving.

Refs #2468_

* Fix(ui): stop animations while the app is not visible. 
  _The home animation kept a CPU core busy with the window minimized. Flutter
stops frames once the app is hidden, but on Wayland a minimized window is
only inactive, like a window without focus, so nothing stopped. Turn
TickerMode off for the whole app while it is hidden or paused, and on
desktop while it is inactive too; on a phone inactive is still on screen.
The connection button's timer already follows TickerMode, so it drops its
own lifecycle check.

Fixes #2468_

* Fix(tv): add profile sheet crashed on low screens. 
  _On Android TV in landscape the add profile buttons and the phone import
panel can be taller than the 85% the sheet with free configs may grow to,
so its initial size went past its maximum and DraggableScrollableSheet
failed the 'initialChildSize <= maxChildSize' assertion. Let the sheet
grow as far as the buttons need, capped at full height, and keep the
initial and minimum sizes inside that.

Fixes #2472_

* Fix(ui): keep menus clear of the system bars. 
  _The profile menu in the bottom sheet put its last item, Delete, under the
Android navigation bar. MenuAnchor places the menu against the whole screen
and only avoids display features, so report the status and navigation bars
(and the keyboard) as display features: the menu now opens above the anchor
when it does not fit below.

Fixes #2477_

* Feat(linux): router service mode for the whole network. 
  _On Linux, the new Router service mode sends hiddify-core's `router-mode`:
the VPN, for every device this machine routes, with incoming connections
and port forwards still working (hiddify-core docs/router-mode.md).

A change between VPN and router mode reconnects instead of hot reloading,
as the core readies IP forwarding only when it starts. Windows, macOS and
the tray menu offer only the modes their platform has._

* Refactor(ci): update workflow to allow manual dispatch and simplify artifact upload logic. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-app. 

* Merge pull request #2465 from Dv2Corn/fix/profile-title-base64. 
  _fix(profile): accept a base64 profile-title without padding_

* Fix(profile): accept a base64 profile-title without padding. 

* Update warp name to 🟠Warp & 🔴Psiphon. 

* Feat(linux): AppImage VPN, RPM package and recovery from a crashed core. 
  _- The AppImage connects VPN through a root copy of itself started with
  pkexec (asked once per session) instead of refusing VPN mode; AppRun
  undoes the routing that service left if it dies.
- While a VPN runs in the service, the app checks the service every 2s
  and reports a service that died or restarted instead of staying
  Connected, and restores the system proxy.
- Resuming the app no longer points the background client at the app's
  own core during a VPN (the "hiddify service not found" errors).
- RPM package: make_config.yaml, a linux-rpm-release target (leaving out
  libsentry's Ubuntu-only libcurl symbol version), and rpm in the Linux
  CI build.
- File log lines carry the error of a log record._

* Fix(vpn): a profile update keeps a VPN through the service connected. 
  _On Windows and Linux (and macOS builds without a Developer ID) a VPN runs in the
admin service, whose control port refuses the core's hot reload. A profile
update or a changed option therefore disconnected the VPN and connected it again
through the CLI.

- A changed config is sent to the service as the start sends it, a snapshot
  without file paths, and hot reloaded there: the TUN and the connections stay.
- A change the hot reload cannot apply restarts the engine inside the service,
  in one call; a VPN switched to a proxy mode still starts anew.
- After either, the listeners follow the engine again, and the system proxy
  hand-off follows the new config.
- A Network Extension, which has no reload, restarts without trying the call it
  refuses._

* Fix(vpn): set the system proxy of the VPN service from the app's own core. 
  _The VPN service runs as root and cannot set the user's system proxy on Windows
and Linux (the user's D-Bus/Wayland session and registry are out of its reach).
It now reports where its config wanted it, the system proxy mode or a profile's
own proxy inbound beside the TUN, and the app's core, which runs as the user,
points the system proxy there and restores it on disconnect.

A proxy mode whose profile needs administrator rights now runs the service
without its TUN instead of silently connecting the VPN._

* Feat(desktop): run the core in a process of its own. 
  _On desktop the core ran inside the UI process. macOS puts a background UI in
App Nap, which also throttled the core and collapsed proxied throughput on
long-RTT links (#2343). The app now starts the core as a separate process and
talks to it over gRPC as before:

- Windows: core\Hiddify.exe, macOS: Contents/Helpers/Hiddify Core.app, both
  named Hiddify with their own icon; Linux: HiddifyCli, shown as hiddify-core.
  Without the launcher (tests, an older core) the core still loads in-process.
- The core stops cleanly, restoring the system proxy, when the app quits or
  crashes; if the core crashes, the app starts it again.
- macOS: the helper is built and signed by embed-core-helper.sh, inheriting the
  sandbox only in the App Store build (the others are not sandboxed); it checks
  in as a background app for its Activity Monitor icon and holds an activity
  against App Nap.
- Linux: the core starts in its own folder, which HiddifyCli from older cores
  needs to find its library._

* Fix(connection): a core that fails to start is a failed connect. 
  _On Android and macOS the app follows the core's status while the
platform's service is up, and left stopped to the platform. But the
service stays up when the core fails, a config sing-box refuses for
one, so the core's error was dropped and the app stayed connecting with
nothing behind the VPN. A stop with an error is now the outcome of the
connect: the error is shown, the service is taken down, and the plain
stop it then reports does not replace the error._

* Fix(grpc): use android.util.Base64 for decoding private key to support older Android versions. 

* Feat(profiles): name an OpenVPN profile after it. 
  _A .ovpn file is named OpenVPN, and an ovpn:// link by its name, else
OpenVPN, instead of its first line or the scheme._

* Feat(keep-top): a clearer dialog with the working ones, regions and a quick test. 
  _The keep top dialog asks one question: how many of the fastest keep
running, the working ones, or all of them, picked from the keep button's
menu, with the regions to keep proxies of beside them, searchable by name.
A quick test, on by default, picks before every proxy is tested. The
dialog opens from the funnel in the proxy list's bar and from the end of
the list, no longer by itself when a big profile connects. The end of the
list says what stays after the test and what stayed.

Choosing the proxies by hand runs them all while the picker is open, and
its region filter groups the rare countries, names them and is
searchable. The quick test and the regions reach the core: the settings
model dropped what it had no field for._

* Fix(profile): count a failing subscription's 3 days from its last success. 
  _A subscription that broke before the app update, or while the app was
closed, began its 3 days only at the first failure the app saw. It now
counts from when its update fell due: the last success plus its update
interval, so a long broken one stops updating after its first failed run._

* Fix(proxy): the proxy details show an invalid config's whole reason, wrapped and copiable. 
  _The core folds why a config could not be read into its type, which the
header chip cut off past the dialog edge; the chip now wraps the whole
text and can be selected, such a proxy reads as failed, and the failure
box has a copy button._

* Fix(windows): skip url protocol registration from temp folders and when unchanged. 
  _A handler pointing into %TEMP% breaks once the folder is cleaned and is flagged
by AV heuristics (Sigma: Suspicious Shell Open Command Registry Modification).
Also skip the registry writes when the handler is already registered._



## v5.5.5 (2026-11-04)

#### Other

* Feat(proxy): the proxy details show the home card's proxies live and fade cached results. 
  _The details of the home card's server or chain hop, which the proxies list may not
hold, now follow the main list, so a test's result shows. A ping or speed from an
earlier run is faded, as in the proxy list, until a test of this run replaces it._

* Feat(profiles): a share dialog with the link's QR code and the config as a file. 
  _The share menu becomes one dialog: the subscription link with its QR code, and the
configuration JSON to copy, share or save. The file is shared as text/plain, so apps
that do not take JSON, Telegram among them, are offered on Android. A file name with a
space or a non-ASCII letter is shared from its real path._

* Feat(proxy): add alternating display for slow connection status. 

* Merge pull request #2440 from veto9292/fix/next-release. 
  _feat(proxy): one sharing dialog, LAN sharing toggle, live chain hop state_

* Feat(settings): a tap on the sharing row opens the proxy dialog. 
  _The row no longer turns sharing on or off; its switch does._

* Feat(proxy): no Turn off in the dialog, no QR button while sharing is off. 
  _The dialog only turns LAN sharing on; turning it off is the sharing row's switch, whose QR
button shows only while sharing is on._

* Refactor(proxy): drop the translated Turn off text. 

* Refactor(proxy): drop the Turn off text. 

* Feat(settings): Connection sharing row in quick settings. 
  _In quick settings the LAN sharing row is titled Connection sharing, with no leading icon.
Its QR button, on a tonal background, shows whether sharing is on or off and opens the
proxy dialog on Other devices; the switch turns sharing on or off._

* Feat(settings): translate the Connection sharing row's text. 

* Feat(settings): text for the Connection sharing row of quick settings. 

* Style(proxy): Turn off in the look of Turn on sharing. 

* Feat(proxy): turn LAN sharing on and off in the Other devices tab. 
  _Showing Other devices no longer turns sharing on. While it is off the tab shows its content
faint, under Turn on sharing; while it is on, Turn off sits beside Close._

* Feat(proxy): translate the texts to turn LAN sharing on and off. 

* Feat(proxy): texts to turn LAN sharing on and off in the proxy dialog. 

* Refactor(home): show the hop's label as the core sends it. 
  _The core now leaves out the state's emoji itself._

* Feat(home): show the hop's live state while it sets up. 
  _While the core still sets the hop up, the chain row shows what it runs and
what it is doing in place of the IP's placeholder, and an animated icon in
place of the flag's: an hourglass while it connects, a clock when it is
slow, a fingerprint while WARP registers, a magnifier while it searches,
arrows while it reconnects. Once the core says ready, the flag and the IP
wait for the first ping as before._

* Feat(proxy): turn LAN sharing on when Other devices is shown. 
  _Opening the dialog on Other devices, or switching to it, turns sharing with other devices
on, so the side is never off and its off card is gone._

* Refactor(proxy): drop the translated texts of the sharing-off card. 

* Refactor(proxy): drop the texts of the sharing-off card. 

* Fix(proxy): in VPN mode show only Other devices, never This device off. 
  _In VPN mode this device's apps already go through the VPN, so the dialog shows only the
Other devices side, without the tabs. This device has no off state; only sharing with
other devices can be off._

* Feat(proxy): say a side of the proxy dialog is off, with Turn on. 
  _This device is off in VPN mode while the local port is not kept open; Other devices is off
while LAN sharing is. Such a tab shows only a card with Currently off and Turn on, and Close._

* Feat(proxy): translate the texts for a side that is off. 

* Feat(proxy): texts for a proxy dialog side that is off. 

* Feat(proxy): the Other devices tab works like This device. 
  _The LAN sharing tab gets what This device has: copyable IP, port, user and password, the port
and the password edited in place, a warning with Set password while the network's port has no
password, and Copy link with Telegram and full links. LAN only and SOCKS5 proxy become one line;
on no local network the code's place says so. Both tabs share one frame and one set of fields,
and the QR dialog keeps only what the profile share needs._

* Feat(proxy): translate the Other devices tab texts. 

* Feat(proxy): texts for the Other devices tab of the proxy dialog. 

* Style(proxy): space the This device buttons like the Other devices tab. 

* Feat(proxy): one dialog for this device and other devices. 
  _The local proxy dialog becomes the This device tab: setup steps, copyable server, port and
password, the port and password edited in place, a warning while no password is asked, and
Copy link with Telegram and full links. LAN sharing is the Other devices tab, unchanged._

* Feat(proxy): translate the This device tab texts. 

* Feat(proxy): texts for the This device tab of the proxy dialog. 

* Refactor(home): drop the hop's name after its IP in the chain row. 
  _The row shows the IP or the state and the chain chip again; a tap still shows
the hop's proxy info and a long press its configuration._

* Feat(chain): the unblocker icon as a double door the traffic passes. 
  _Seen from above: three dots run into the shut door and wait, it opens, they
drive through one after another, and it shuts again. Replaces the opening
door on the proxy card, the chain timeline, the connection check and the
home badge; shut and empty while the unblocker is off, waits or fails._

* Feat(notification): manage service notification lifecycle with active state and synchronization. 

* Chore(core): hiddify-core with display types that show why a proxy failed. 

* Feat(json-editor): a soar outbound template. 
  _The JSON editor offers the soar outbound (Soar DNS tunnel) beside dnstt and
masterdns, with "auto" resolvers, which run Soar's resolver discovery._

* Chore(core): hiddify-core with Soar, soar:// links and shared resolver discovery. 

* Feat(settings): a default proxy for the select group. 
  _Until the user picks a proxy, the select group starts on the balancer;
the routing options now offer the lowest ping and the profile's first
proxy as well (default-proxy in hiddify-core)._

* Feat(proxies): one ping per proxy, a steady lowest-delay pick, and cached pings that only sort. 
  _hiddify-core with one URL test per proxy at a time, a lowest-delay pick
that stays 30 s after a switch, a relative tolerance, stable proxy tags
across subscription updates, and the MONITORING and LOWEST log lines.

A ping cached from the previous run is not shown and decides nothing;
the proxy list sorts by sort_delay, which carries it until the real
ping arrives, while url_test_delay stays 0 for it.

On Android the VPN service shares the app's process, so a log listener
on each gRPC channel logged every core line twice; the second listener
is skipped there.

The Windows installer launches the app through the shell and clears a
"run as administrator" compatibility layer left on its path, which made
the launch at the end of Setup fail with error 740._

* Feat(settings): "Use xray-core when possible" is off and hidden. 
  _The switch is gone from the general settings. A value saved before is
ignored: the core gets false, and subscriptions are downloaded with the
plain HiddifyNext user agent, never HiddifyNextX. The preference stays
stored so old backups still import._

* Fix(routing): the system services rule is off by default. 
  _Apple, Microsoft, Android and Linux services go through the proxy unless
the user turns the rule on. A list already saved keeps its switch._

* Feat(routing): the system services rule follows the platform. 
  _Apple services on iOS and macOS, Microsoft services on Windows, Android
services and push on Android, distro updates on Linux. A list saved under
the old builtin:appleDirect name keeps its rule._

* Chore(core): hiddify-core with Fake DNS, WARP and MASQUE fixes. 
  _- fix(config): Fake DNS no longer stops the core at Connecting
- fix(proxies): the main list shows a spreading balancer's fastest member
- hiddify-sing-box: Fake DNS fall-through logged at debug, a WARP restart during a network change
  no longer crashes, why a proxy failed is kept, the masque outbound no longer registers WARP
  devices (the warp endpoint does, and takes a link's device)
- ray2sing: masque:// links to WARP are warp endpoints with mode masque; h2=1 and publicKey read
- feat(hcore): OutboundInfo.error_

* Feat(proxy): the proxy details say why it failed. 
  _A long press on a proxy shows its details; a failed proxy now has a "Why it failed" box with what
the core reports (OutboundInfo.error, hiddify-core a5a5091): the error of its last test, or why it
is not ready, such as a refused WARP registration or a MASQUE tunnel that does not connect. The
text can be selected and copied.

hcore.proto regenerated for the new field._

* Feat(settings): Extra Security WARP offers its tunnel, licence and MTU only. 
  _Extra Security is a privacy layer behind the user's pick, not a way past filtering. Its WARP no
longer shows the endpoint, the custom server and port, MASQUE and AmneziaWG settings, and no
longer sends them: it takes the endpoint Cloudflare assigned and the core's MASQUE and AmneziaWG
defaults, so a value saved before does not stay in effect unseen. The Unblocker keeps them all._

* Fix(core): a reconnect is not logged as a stream error. 
  _Every disconnect and reconnect logged "Stream error: gRPC Error (code: 2) HTTP/2 error: Connection
is being forcefully terminated (errorCode: 10)". Closing the VPN closes the core and its gRPC
server, which cuts the log stream: the same normal end as a core that is not running, which was
already logged at debug. Any other stream error is still an error, and the stream is armed again
at the next start as before.

Tested: grpc_errors_test with the error grpc-dart raises; on the Android emulator, a disconnect no
longer logs it. http2 is a dev dependency for the test._

* Ci(virustotal): skip the IPA and show the counts as static badges. 
  _The release badges showed "Error 429": the live badge service asks VirusTotal with one shared key,
which is over its quota for every file. The scan job reads each file's count with our key anyway;
it now writes it into the notes as a static shields.io badge (green at 0, yellow up to 3, red
above, "scanning" until VirusTotal has a result), and a rewrite of the download table keeps them.

VirusTotal rejected the IPA with HTTP 409, which failed the whole scan step: it is no longer sent,
and its row shows "-". The AppImage tar.gz is scanned now. One scan runs at a time (the draft and
the release scan shared the key's quota), a rejected file no longer stops the report and the
badges, and the report looks once more for files still being analysed.

Tested: prepare_release_notes.py on the v5.5.1 body with sample counts, and the rewrite after the
Store-signed MSIX keeps them._



## v5.5.0 (2026-11-03)

#### Other

* Fix(profiles): list the profiles when one of them can not be read. 
  _One profile saved with headers or choices this version can not read, or a
subscription saved without its URL, failed the whole list: the subscriptions
page showed an unexpected error and the log only "error getting profiles".
Such data is now left out with a warning, a profile that still fails is left
out of the list alone, and the log names the error.

Fixes #2422_

* Chore(core): hiddify-core with the Docker image fixed. 
  _The image runs the binary the release archives hold now (hiddify-core issue #166)._

* Chore(core): hiddify-core without the OpenWrt feed releases. 
  _The core's releases no longer publish one feed release per OpenWrt architecture; the packages are in each version release._

* Feat(proxies): speeds kept between runs, sorting by them, and a clearer proxy picker. 
  _Speeds
- Upload and download results from an earlier run show faded until tested again;
  the speed test dialog clears them all ("Clear saved results").
- Sort by upload or download speed: this run's results, then the earlier ones,
  then the other speed, then ping.
- The speed chip shows the gauge only before a test; once tested, the arrows say
  which is which; both failed is one gauge with a cross, and a failed ping with
  both speeds failed shows the ping's cross alone. On a small screen the home card
  shows the two speeds on two lines.
- A tap tests the upload, or both when both show; a long press the download, on
  the home card too. The speed test button always opens the dialog first, which
  says more data is more accurate.

Proxy picker and big profiles
- The picker's rows only choose; its ping and speed test buttons test the shown or
  chosen proxies. Proxies the core does not run show no ping. Not connected, a
  card says so, with a connect button.
- Filters: chosen (on by default: every chosen proxy in the list), answering,
  paused, protocol and country, with the countries of fewer than 5 proxies under
  one "Others" entry; the chosen ones the filters hide stay in a tray at the
  bottom. "Use these N" applies the choice.
- The card at the end of a big profile's list keeps the fastest N from one button,
  N picked from its chevron, and lays out in two columns when there is room.
- The proxy list has two columns on a usual window, so the names show.

- hiddify-core: speeds kept between runs and ClearSpeedTests; a spreading balancer
  stands for its fastest proxy._

* Feat(proxies): choose the proxies a big profile runs, and a speed test of both ways. 
  _Choose proxies: besides keeping the fastest N, the user picks the proxies that run
on every connect; their tags are kept in the profile's user override (keepTags)
and go to the core as keep-tags.
- The picker lists the profile's proxies as the proxy page does, with ping and
  speeds, sorts them by ping, download or upload, and filters them by status,
  protocol and country, each filter counting with the others in place.
- Chosen proxies stay in the list by default; with that filter off, those the
  filters hide stay in sight in a tray at the bottom.
- Its ping and speed test buttons test the shown or the chosen proxies; a tap on a
  row only chooses it. Paused proxies can be run for the while, and go back as
  they were when the picker is dismissed.

Speed test: a long press on the speed test button sets it up: download, upload or
both, how much through each proxy, and how many of the fastest, with the data it
takes. A proxy row shows both speeds; a tap tests the upload, a long press the
download. The upload test warning is gone: the dialog shows the data first.

- hiddify-core: keep-tags, keep-top keeps exactly the count asked for and shrinks
  without new pings, and one proxy's tests take turns._

* Fix(core): start the core again once the stop before it is done. 
  _A restart (as when the IPv6 mode changes and a hot reload can not apply it) sent
Stop and then Start at once. The core answers Stop at once and stops in the
background, and refused the Start while still stopping (INSTANCE_NOT_STOPPED),
which showed as an unexpected failure with the connection down. The start is now
asked again until the core has stopped, for 10 seconds at most, on macOS and on
Windows and Linux._

* Feat(inbound): a local proxy without a password, and its own port for LAN sharing. 
  _Browsers can not send a SOCKS5 password, nor can a system proxy, so the local port
asks for none unless the user turns on "Require password"; the switch says which
apps can not use it then. In VPN mode the local port stays closed unless "Keep open
in VPN mode" is on. Sharing with the local network gets a port of its own (12338 by
default), always asking for the secret.

- Inbound settings in groups: local proxy, local network sharing, other ports;
  tproxy, redirect and direct off by default and only where the platform has them.
- A generated secret is 8 characters in parts of four joined by a dash, hidden
  until asked for; it can be changed beside the password, or removed at the
  user's own risk.
- Proxy mode is manual: picking it shows how to point apps at the local proxy,
  with a "Don't show again"; a small "Manual" tab beside quick settings shows it
  again.
- The Mac App Store build starts in VPN mode and offers no system proxy.
- The app's own requests send the secret only when the local port asks for it.
- hiddify-core: the ports above._

* Feat(proxies): a gauge icon for the upload speed test. 
  _The upload test button, the speed chip and the upload size setting show a
speedometer, which reads as a speed test better than an upload arrow._

* Feat(profile): stop updating a subscription by itself after 3 days of failures. 
  _A subscription whose update has failed for 3 days is left out of the automatic
updates, so a dead link no longer retries on every round. A manual update still
runs, and a profile that updated since the failures began counts as recovered._

* Fix(ios): the packet tunnel always runs with the memory limit. 
  _iOS ends a packet tunnel that outgrows its memory budget. The core turned
the limit on at each start, but the extension set it from the app's setting
while it waited for the first start, so the limit could be off until then.
The extension now always turns it on, and the setting, which could not turn
it off on iOS, is hidden there._

* Fix(macos): the App Store build leaves out all that asks for root. 
  _The App Store build could not reach the administrator prompt, but the code
was in its binary. A Swift condition set only by AppStore.xcconfig now leaves
out the AppleScript prompt that installs the VPN service and the command line
modes the root service runs the app in, and the app does not start the
service's install flow in an App Store build either._

* Feat(update): download and install updates outside a store. 
  _The update check never found a 5.x release: it skipped GitHub pre-releases,
and the workflow marks every release as one. It now reads the version from
the tag (skipping the rolling "draft" release), takes the newest, and runs
once a day on its own outside a store, with an option to ignore a release.

"Update now" downloads the file for this install and starts it: the APK for
the device's ABI through the system installer, the Windows setup, the
AppImage in place of the running one, the Debian package, or the macOS disk
image. The portable zip and other installs open the release page, as does a
failed update.

Store builds never offer a download: every iOS build and an MSIX package now
count as store builds, the store prompt runs only where its lookup works
(Google Play, iOS), and the Google Play build does not ask to install
packages._

* Feat(chain): edit the WARP settings of each chain hop. 
  _Each hop now edits what the core reads for its WARP peer: where the peer
comes from (the endpoint Cloudflare assigned, a scan, or a custom address),
the MTU, and the scanner, MASQUE and AmneziaWG tunnels, folded away as
sections with the WireGuard noise. The blocks are kept as JSON, and one that
changes nothing is not sent, so the core keeps its defaults.

Extra security dials through the user's pick, so it never scans; the custom
address is the WireGuard peer, so the MASQUE tunnel does not show it. An
older unblocker clean IP that also chose the source moves to the source:
an address to the custom endpoint, auto/default/random to the scan.

Based on hiddify/hiddify-app#2424, fitted to the tunnel choice the app has
instead of splitting the chain mode._

* Feat(proxies): keep the fastest proxies of a big profile, and test their speed. 
  _Keep top: a profile with more than 20 proxies asks once, when it is added,
chosen or connected, how many of its fastest proxies run (3 to 30, or all).
The answer is kept in the profile's user override; a subscription's
keep-top header decides when the user has not. At the end of the proxy list
a card shows how many run, finds the fastest while their first pings come
in, and offers to change how many or to run them all again.

Speed: the upload button over the ping button tests every proxy in the
list; above the settings' limit (20) it asks first, showing the data it
would use, and offers to keep and test only that many fastest. Each row
shows its upload speed under the ping; a long press on the ping, or a tap
on the speed, tests it again. The home card shows the selected proxy's
upload speed, also tested by a long press on the ping under the connect
button. A long press on any upload button sets how much a test moves:
1, 5, 10 or 50 MB, also in the general settings.

Proxy info: the dialog shows the flag, the type and status, then the IP,
country, organization and server, and the ping, upload and download speed,
each tested on a tap and followed live._

* Build: hiddify-core with keep-top and the upload and download speed tests. 

* Fix(ui): no duplicate keys when a switcher's child comes back fast. 
  _AnimatedSwitcher keys each child's transition by the child's own key, so a
child that comes back while its earlier self still fades out twice (a flag,
its cached look and back, faster than the fade) leaves two children under
one key in its stack, and the tree breaks with "Duplicate keys found". The
uniqueKeysLayout drops the earlier one at once instead._

* Fix(workflow): update MSSTORE_PRODUCT_ID reference to use secrets. 

* Build: hiddify-core with the benchmark's query sizes and parallel runs. 

* Build: hiddify-core with the bounded quick check. 

* Build: hiddify-core with the smart pool tuned past MasterDnsVPN's balancer. 

* Build: hiddify-core with the libxray share link fix and the DNS tunnel benchmark. 
  _- fd05708: the core builds again with libxray v1.261031.0, whose share link
  converter takes a key and returns JSON
- f17a10c: hiddify-sing-box e33a72aed, with the MasterDnsVPN fix for
  resolvers on one IP and several ports, smart_pool.duplicate and the DNS
  tunnel benchmark_

* Fix(settings): pickers no longer choose on the TV remote's arrow keys. 
  _The choice dialogs (language, theme, region and the other settings lists,
the routing radio lists, the action at closing) are RadioGroups, which
select the next or previous radio on an arrow key. As they close on a
selection, the first press of a TV remote's down key picked the next item
and closed the dialog, so nothing further down could be chosen. Inside
them the arrows now move the focus, and OK, Enter or a tap selects; the
focus starts on the current choice.

The language list puts Persian second, after English, with the lion and
sun flag the region row shows for Iran, also on the language row while
Persian is selected._

* Fix(home): a smaller connect button on short screens, and no grey focus. 
  _On a TV, a phone held sideways or a small window the connect button and
its light took most of the height. The button is now drawn at full size
and scaled as a whole, light and badges included: full size from 860
logical pixels of height, down to 65% at 640 and below (about 115 px on
a 720 px Android TV).

Its ink used an opaque grey as the focus color, so a TV remote's focus
or pointer covered the whole face and hid the logo. Hover and press now
only tint the face lightly, and focus shows a ring round the button._

* Feat(profiles): add a link to Android TV from a phone on the same Wi-Fi. 
  _On Android TV, the add profile sheet shows a QR code in place of the camera scanner. A phone
that scans it opens a small page served by the TV on the local network, with the steps to
follow, pastes a subscription link and sends it; the TV shows what arrived and imports it only
when the user presses Import with the remote.

The page is served only while the sheet is open, on the TV's LAN address (from the core's
GetLANIP) at a random port, and answers only at a 6 digit code that is new on each opening.
After 10 wrong tries from any devices the page locks until the sheet is opened again. It serves
only local network addresses, checks the Host against DNS rebinding, refuses large texts, and
needs no script or outside resource. The TV is detected by the leanback feature or the
television UI mode._

* Feat(home): the hop row names what the hop runs and what it is doing. 
  _After its IP, the hop row shows the core's name for the hop and its live state, such as
"WARP · MASQUE", "WARP · Auto 🔑 Registering..." or "Psiphon ⏳ Connecting...". A tap shows
the hop's proxy info; a long press opens the chain configuration._

* Feat(home): chain badge as its glyph on a seal; the unblocker as an opening door. 
  _The chain hop on the connect button is its glyph in the chain's colors on a white seal with a
soft glow: it breathes while extra security connects, shines once up, shakes when it fails,
and tells a screen reader the chain and its state.

The unblocker gets the proxy through, it does not secure it, so it is no longer a lock or a
key: it is a door that swings open on its hinge, on the badge, the proxy card and the chain
header, shut while it waits or fails. The chain page and connection check show it open._

* Feat(chain): choose the WARP tunnel, and let the unblocker's scanner find the rest. 
  _Both WARP hops get a Tunnel setting: Auto (the core races WireGuard, AmneziaWG and MASQUE and
keeps the fastest), WireGuard, AmneziaWG or MASQUE, sent as the core's chain mode.

The unblocker's WARP is all auto by default: the scanner finds the endpoint, and with no noise
set it also finds the noise that gets through, remembered per network. Clean IP, port and noise
show "Auto" until set; MASQUE hides them, as it uses none of them._

* Feat(proxies): keep the WARP scanner's endpoint behind a magnifier. 
  _The core appends the endpoint the scanner found to a WARP proxy's type. The proxy list and
the home card show a magnifier in its place; a tap shows the endpoint, another hides it._

* I18n(ru): polish the Russian locale. 
  _From hiddify/hiddify-app#2430 by Hollicsh: the polite "Вы", "Обход блокировок" for the
unblocker, clearer chain and dialog wording. Kept "Conduit" (Psiphon's product name) and
"padding" (a TLS term, not layout margins), and «» quotes as in the rest of the file._

* Build: hiddify-core with XDRIVE, Xray-core v26.10.31 finalmask and MasterDNS. 
  _The core now reads patterniha's Xray-core links (merge, dialMode oob, cs,
hellochrome_120), xdns over DoH and udphop masks, and XDRIVE profiles
from links and Xray JSON, and ships the with_xdrive tag._

* Feat(quick-settings): extra security and proxy unblocker as two plain rows. 
  _The chain part of the quick settings sheet was an App, Extra security, Main
profile, Unblocker, Filtering diagram that users found hard to read. It is
now two rows in the style of the sheet's other rows, extra security first:

- a tap on the row turns the feature on or off; only one can be on, as
  there is a single chain status;
- the method button opens the chain menu in place (off, Psiphon, WARP,
  configuration) and reads "Off" while the feature is off; the menu now
  checks the current choice;
- the icon lights up while on: a green shield for extra security, an
  orange key for the unblocker (also on the home proxy card);
- while on, the subtitle shows short hints in turn, every five seconds,
  the old one fading out before the new one comes in.

The previous layout is kept and comes back with _classicChainLayout in the
quick settings sheet. LAN sharing is renamed "Share on local network" and
shows its icon there._

* Feat(json-editor): add a masterdns outbound template. 
  _The core gained the masterdns outbound (MasterDnsVPN over public resolvers):
the JSON editor offers it as a type and a template with domains, resolvers,
encryption and key._

* Feat(routing): Apple services built-in rule, read-only built-in rules, duplicate and copy. 
  _A new built-in rule sends Apple's services (App Store, iMessage, TestFlight,
iCloud) direct, on by default, with the geosite-apple rule set and the main
domain suffixes as a fallback.

Built-in rules open read-only: a lock on the tile, no save button, and a red
shaking notice on any tap saying the rule cannot be changed and should be
duplicated instead. Any rule can be duplicated from a long-press (or
right-click) menu or, for a built-in one, a button on its page; the copy is
placed after the original, disabled, and opens for editing.

Rule tiles show the outbound in colour with an icon (direct, proxy, block);
rule-set chips are labelled URLset and show a short host/file form; tapping
a list opens a dialog with every value in full and a "copy all" button._

* Fix(settings): IPv6 off by default with an explained opt-in, and a "Sing 15" TUN stack default. 
  _IPv6 routing has three modes: off (IPv4 only, the default), prefer IPv4 and
prefer IPv6. Turning it on asks for confirmation and an info dialog explains
why it is off: most proxies have no IPv6, and a connection the proxy cannot
carry breaks pages in browsers (hiddify-app #2420). Old "enable" values
migrate to prefer IPv4, everything else to off. A subscription may set the
mode with an ipv6-mode header.

The TUN stack gets a "Sing 15" choice as the new default, which sends no
stack to the core so sing-box 1.15 picks its own; the other stacks are
still selectable._

* Fix(proxies): keep pinging after a hot reload or an idle half hour. 
  _Rows of the proxies page stayed on the waiting animation for good. A
profile update whose subscription rotates its credentials hot-reloads
dozens of outbounds, and each one started over with no ping and waited
for the next test cycle, or for the next 10-minute tick when a cycle was
running. The monitoring also stopped testing once nothing had been routed
for 30 minutes, and the app watching the list did not count as activity,
so only a tapped row still got a ping.

hiddify-core 6ba0d6d: a replaced outbound keeps its last ping as a cached
one and is tested at once, only the changed outbounds are tested after a
hot reload, restarting the idle-stopped monitoring counts as activity,
and the proxies stream keeps it active while the page is open.

The waiting animation loops in 2.8 s instead of 1.5 s: a page of rows
waiting for their first ping reads as calm, not busy._

* Fix(ui): stop leaking a CurvedAnimation on every rebuild of an animated widget. 
  _The app grew to 17 GB over a few days. Every rebuild of a flutter_animate
Animate widget built one CurvedAnimation per effect, which registers itself
on the widget's animation controller and is never disposed; proxy tiles, the
connection button and the active proxy card rebuild on every ping and stats
tick, so the controllers' listener lists grew without bound
(gskinner/flutter_animate#155). AnimatedText and the profile tile's action
button did the same inside an AnimatedSwitcher transition builder, which the
switcher calls again on every rebuild because the closure is new each time.

flutter_animate 4.5.2 is vendored under third_party/ with the one-method fix
of upstream PR #166, drive(CurveTween(...)) instead of CurvedAnimation, and
pinned through dependency_overrides until a release carries it. The two app
widgets use drive() as well.

Measured on the macOS debug app with GC'd allocation profiles: before, live
CurvedAnimation instances rose from 2053 to 3228 in 90 s and were never
freed; after, they stay at 90 and the Dart heap is flat._



## v5.4.0 (2026-11-01)

#### Other

* Merge branch 'main' of https://github.com/hiddify/hiddify-app. 

* Merge pull request #2426 from veto9292/fix/next-release. 
  _feat(proxy): show the proxy and the chain hop as separate steps_

* Feat(i18n): translate the proxy row's status and signal style texts. 

* Feat(proxy): add a Signal style switch to the proxies page menu. 
  _A checkbox in the app bar's more menu, the same switch as a long press on a ping. Each row is keyed by its proxy, so a pop follows its proxy when the list re-sorts._

* Feat(proxy): redesign the proxy row with animated status and a logo signal. 
  _Each state has its own look: loading, ping, failed ping, connecting, registering, searching, reconnecting, and a proxy that gave up. The ping shows as a number or as the Hiddify logo lit like signal bars; a tap on it tests only that proxy and a long press switches the style. A cached IP shows its flag faded; this run's flag and ping pop in only when they arrive._

* Feat(i18n): add the proxy row's status and signal style texts. 

* Feat(proxy): remember whether pings show as numbers or as a signal. 
  _Saved like the sort choice; numbers by default. A URL test with one proxy's tag tests only that proxy._

* Feat(proxy): tell each proxy row's state from the core's status. 
  _A row reads the core's status first (connecting, registering, searching, reconnecting, failed), and only a ready proxy is judged by its ping. The type loses the status mark the core adds while not ready, since the row shows the status itself._

* Feat(proxy): show the proxy's status in the proxy info dialog. 

* Feat(i18n): translate the proxy info dialog's status texts. 

* Feat(i18n): add the proxy info dialog's status texts. 

* Feat(proxy): make the card's chain row one short line. 
  _The hop row drops to 44 px: a smaller, squarer flag, the IP or the state,
then the chain type in a chip with its mode as a badge. The rail stops
5 px from each flag._

* Feat(home): show the chain hop as a badge on the connect button. 
  _Its animated icon on a disc on the rim, ringed by the hop's state; shown
only with the chain on and the core running. A tap opens the connection
check._

* Feat(connection): bring back the connection check sheet, fixed. 
  _The summary names the first step that is stuck, in connection order; the
unblocker's row comes first; the hop follows the card's slow and failed
clock; one "Test again"; no Hiddify row; the chain's own icon; a picked
group shows as on the card; the fastest row shows only with lowest or as
the way out of a dead proxy._

* Fix(proxy): offer "Switch to fastest" only for a proxy picked by hand. 
  _A picked group such as balance is never offered the switch._

* Feat(i18n): translate the connection check texts. 

* Feat(i18n): bring back the English texts of the connection check. 

* Feat(home): offer "Switch to fastest" in the ping row. 
  _The ping sits in a pill. When the selected proxy is dead and the fastest
answers, the pill turns green with a crossed WiFi icon and "Switch to
fastest"; a tap moves the main group to lowest. With no live proxy it
turns red and says "Unavailable"._

* Feat(i18n): translate the text for an unavailable proxy. 

* Feat(i18n): add the English text for an unavailable proxy. 

* Refactor(proxy): remove the switch button from the card. 
  _"Switch to fastest" moves to the ping row under the connect button._

* Refactor(home): remove the chain pill beside the ping. 
  _The proxy card already shows the hop's state._

* Feat(home): show the chain hop's state beside the ping. 
  _A small pill with the chain icon and its state: a spinner while the hop
connects, a check once it is up, an empty circle while it waits for the
proxy, an error icon when it fails. It only shows the state; it has no tap._

* Refactor(home): remove the switch button next to the ping. 
  _The proxy card already offers "Switch to fastest" in the dead proxy's
row, so the second button by the ping is gone, with its unused action._

* Fix(proxy): keep the card's flag loading until this run's IP arrives. 
  _A failed IP lookup no longer turns the flag into a question mark and
empties the IP; both keep the loading look, and the core retries the
lookup with the next ping._

* Feat(home): change the connect button's label with a calm fade through. 
  _The old text fades out first, then the new one fades in, growing
slightly, instead of dropping in from above while the old one fades.
AnimatedText is shared, so the stats sidebar's show more/less label
changes the same way._

* Fix(i18n): match "Switch to fastest" in the other locales. 

* Fix(i18n): say "Switch to fastest" on both switch buttons. 
  _One wording for one action; "lowest" is the core's internal name. The
card's own "Switch to ${name}" text is no longer used._

* Refactor(proxy): label the card's switch button like the one by the ping. 
  _Both buttons select lowest, so the card now uses the same text instead
of naming the core's "lowest" group._

* Feat(i18n): translate the button's connection texts and WARP noise modes. 
  _Persian drops the connection check texts like English; the other 9
locales get the button's 4 connection texts and the 8 noise mode names._

* Fix(i18n): drop the connection check texts and fix two apostrophes. 
  _The connection check sheet is gone, so its texts are removed. The
button's "isn’t responding" and "couldn’t connect" use the curly
apostrophe._

* Refactor(home): remove the chain badge and the connection check sheet. 
  _The connect button no longer carries the chain hop's shield, and its
label and the ping no longer open the connection check sheet. The
button's color and status text stay._

* Fix(home): keep the radar while the chain hop is still connecting. 
  _The core reports connected once any proxy answers, but with extra
security or unblocker the traffic still waits for the hop. The button
now keeps searching until the hop is up, then shows connected._

* Fix(i18n): match the reworded admin and system TLS texts. 

* Fix(i18n): follow the writing rules in the admin and system TLS texts. 
  _Spell out "administrator", use the curly apostrophe and the present
tense, put the settings note in the sentence instead of parentheses,
"Show configurations" instead of "See configs", and the goal first in
the waiting message._

* Feat(i18n): translate the admin, always-on VPN and system TLS texts. 
  _These 25 texts were only in English and Persian: the profile's
administrator preference, the admin background service dialogs,
always-on VPN, the system TLS setting and "Error details"._

* Feat(chain): calm the chain type icons' animations. 
  _Extra security's light now circles the shield slowly (8 s) on a faint
tilted ring, with a short tail; behind the shield it dims and shrinks
gradually instead of jumping. Unblocker's key rocks gently back and
forth (6 s) instead of sliding, turning with a bounce and sparking._

* Feat(proxy): show the card's connection as steps on a rail. 
  _The card lists its steps in the order they connect (proxy then extra
security, unblocker then proxy), each a row with its flag as a node.
A badge on the flag shows the step's state, and the line between the
flags shows the next step: dashes while it connects, a green fill once
it connects, red if it failed. A slow or failed hop says so in its
row; a dead pick offers "Switch to lowest" when lowest answers. The
hop row shows the chain and its mode on one line and opens the chain
settings. Replaces the chain band._

* Feat(i18n): translate the proxy card's connection step texts. 

* Feat(i18n): add English texts for the proxy card's connection steps. 

* Feat(proxy): add an action that switches the main group to lowest. 
  _Selects lowest in the main group with a light haptic; on failure it
shows the existing "Couldn't switch to this proxy" toast._

* Feat(proxy): mark a hop that keeps connecting as slow, then failed. 
  _The card's provider remembers when the hop started connecting: after
15 s it is slow, after 60 s failed. A timer rebuilds the card at each
mark, and the wait starts over once the hop connects or the chain or
its mode changes._

* Fix(proxy): don't count the last run's IP as the current one. 
  _The core sends the IP it cached from the last run, marked from_cache,
until a new lookup replaces it. It may have changed since, so the card
now treats it as not looked up yet._

* Feat(proxy): give the card's server and hop a connection state each. 
  _Waiting, connecting, slow, connected or failed. A step waits while the
step it dials through has not connected: extra security's hop waits for
the server, the server waits for the unblocker. The hop counts as
connected only when it is ready and its ping answers. Also tells when a
dead pick can switch to lowest._

* Chore(core): add IpInfo.from_cache to the app's protos. 
  _The core now marks the IP information of a previous run; the generated Dart
model gains the field, and the Android proto copy also gets chain_hop._

* Feat(settings): IPv6 is a preference, never off. 
  _The routing page offered "IPv6 route: Off" and "Exclusive". Off never
stopped IPv6 from being routed (that would leak it past the VPN) and only
left the local listeners without ::1, while sites with AAAA records still
failed through proxies without IPv6 (#2307, #2420). The core now answers
AAAA by the proxy in use, so the setting is a preference between the
families: "IPv4 first" (default) and "IPv6 first", each with a line that
says what it does. A stored ipv4_only or ipv6_only becomes the
preference nearest it, in the migration and when the value is read._

* Chore(deps): hiddify-core with IPv6 by outbound. 
  _DNS answers and IPv6 connections follow what the proxy in use can carry (3594cd9)._

* Feat(config_option_notifier): improve connection toggle logic and add disconnection wait. 

* Merge pull request #2427 from hiddify/feat/crash-report. 
  _Feat/crash report_

* Fix(home): an unavailable proxy reads like a ping and a tap tests it again. 
  _The capsule under the connect button did not match the ping row it replaces
and a tap opened the connection check. It now reads like the ping row: a
wifi-off icon and "Unavailable" in the error colour, in the ping's own type,
and a tap tests the proxy again; the label above still opens the check. The
green "Use fastest" chip stays beside it._

* Feat(settings): keep the user's remote DNS behind extra security. 
  _A profile's remote DNS (a subscription header or a per-profile override) was
applied whatever the chain. Behind extra security the remote DNS answers
through the hop, which a profile's own resolver was never meant for, so when
extra security is on at connect time, from the settings or from the profile
itself, the user's own remote DNS stays. The core adds DoH through the
profile alone as the remote group's last resort (hiddify-core)._

* Feat(home): one capsule for an unavailable proxy and the way out. 
  _Under the connect button a dead selected proxy showed a wifi icon, "Timeout"
and a separate button. It is now one capsule: "Unavailable" in the error
colour, which opens the connection check, and beside it, when a working
server exists, "Use fastest" in the connected green. "Use fastest available"
is shortened to keep the capsule short in both languages._

* Perf(home): keep the animations from repainting the page on weak phones. 
  _The connect button's timer ran under other tabs, sheets, dialogs and in the
background; it now follows TickerMode and the app lifecycle. Its frame rate
follows measured frame cost (30, 20 or 15 fps of the same frames), so a phone
that cannot keep up gets a steady rate instead of dropped frames and a phone
that can sees no change. The chain icon, chain badge, loading bones, shimmer
skeletons and update spinner get repaint boundaries, so their loops no longer
repaint the whole viewport; the home background is drawn into its own layer;
flags use a rounded-rect clip instead of a path clip._

* Fix(home): draw the connect button's rays and flares at full size. 
  _Since d7426e49 the glow's blurred layer was drawn at half scale round the
button's centre, meant as half resolution. The rays and flares start at the
button's radius, so at half scale they began under the white disc and only
the longest tips ever showed. The layer is at full size again: one bounded
layer, blurred once, which both renderers downsample on their own._

* Feat(logs): offer a crash report on the run after a crash. 
  _When a core crashed, the next run shows a dialog: send a report, or
later. The report is one zip the core builds (hiddify-core
ExportDiagnostics): the crash, OOM and power reports, the stderr and
core log files of both cores, the goroutines of each, the config with
servers, keys and passwords removed, and the app's own logs. The
background core, when it runs in another process, adds its goroutines
and its own zip. The same zip is in the logs share menu as "Diagnostics
report". A crash is offered once: the newest report's name is kept.

Needs the hiddify-core with ListCrashReports, DumpGoroutines and
ExportDiagnostics (the generated stubs are included)._

* Fix(core): a core that is not running is not a stream error. 
  _With the VPN off there is no background core to reach, and every listener
armed on it logged a red "Stream error: ... Connection refused", which
users read as a bug. An unavailable core is logged at debug level; other
stream errors stay errors._

* Fix(logs): anchor the iOS share sheet so exporting a log file works. 
  _Share.shareXFiles was called without sharePositionOrigin. iOS presents the
sheet as a popover and refuses it without an anchor inside the view, so
exporting a log file logged "error sharing file" and showed nothing. The
sheet is now anchored at the middle of the screen, and the error text is
in the log message so the logs page shows it._



## v5.3.0 (2026-10-31)

#### Other

* Build(dependencies): update core version to 5.3.0 and sync subproject commit. 

* Docs: add agent guide for pull requests in hiddify-app. 

* Fix(profile): open the profile editor at once and show the whole config editor. 
  _The page waited for the whole config before showing anything: it generated
it through the core, decoded and re-encoded the JSON and logged all of it,
and re-checked it was JSON on every rebuild. Renaming a large profile meant
waiting for all of that. The profile now shows at once and only the editor
waits, with the JSON work in an isolate; a save made before the config
loads waits for it, so the config is never saved empty.

The editor was a box of 70% of the screen inside a scrolling page: the
wheel over it scrolled only the editor, so its end stayed below the window.
It now fills the room the details leave, and the details scroll on their
own past half the height. A non-JSON config is shown in the text editor
instead of an empty field that overwrote it._

* Feat(settings): choose the WARP noise mode from named presets. 
  _The noise mode was a free-text field defaulting to m4. It is now a list of
the modes the core knows by name, with readable labels in English and
Persian: Standard, Random, QUIC (HTTPS), QUIC handshake, DNS, SIP (VoIP
call), STUN (video call). A mode typed in before stays in the list._

* Build(core): bump hiddify-core for named noise presets. 
  _Includes the wireguard-go fix that kept the WARP reserved bytes out of noise packets, and noise presets (sip, dns, stun, ...) named in WireGuard noise mode and the AmneziaWG ip._

* Feat(home): explain a connection whose selected proxy or extra security is down. 
  _The core is connected as soon as any proxy answers, so "Connected" hid a
dead hand-picked proxy or a chain hop that never came up.

- The button turns amber and its label names the problem ("Selected
  proxy isn't responding", "Extra security couldn't connect"); while the
  hop connects it says so. Tapping the label opens the connection check.
- "Use fastest available" next to the ping selects lowest in one tap.
- The chain hop is a shield (lock for unblocker) on the button's rim:
  check when up, breathing outline while connecting, red cross on
  failure, grey while it waits for the selected proxy.
- The connection check sheet walks the path step by step: core, fastest
  proxy, selected proxy, chain hop, each with its fix._

* Fix(macos): hide Reset VPN profile when there is no Network Extension. 
  _The tunnel service build has no VPN profile in System Settings, so the
option only stopped the service and seemed to do nothing. Show it only
when the system keeps a profile for the app._

* Ci(macos): build the Developer ID app with Xcode 26 so it has an icon. 
  _The app icon is an Icon Composer AppIcon.icon, which Xcode 16 cannot
compile: the macos-15 build shipped without Assets.car or AppIcon.icns
and showed the blank placeholder icon. Build on macos-26 like the App
Store and iOS jobs, and fail the build when the icon is missing._

* Fix(core): stop re-arming bg listeners twice per connect on Windows and Linux. 
  _A stop followed by a proxy-mode start announced the same background client
twice, and each announcement reopened the bg log stream and rebuilt the proxy
and stats listeners, leaving cancelled-before-ready gRPC streams behind on the
only core channel. Announce a client change only when the client changes, and
bound the in-process stop so a stalled channel cannot leave the next connect
stuck on connecting._

* Fix(core): stop orphaned gRPC streams from stalling the core channel in macOS proxy mode. 
  _grpc-dart leaves a streaming call open when its subscription is cancelled
before the call is ready. The macOS "bg" log listener was re-armed twice per
connect, so one log stream stayed open unread and filled the shared 64 KB
HTTP/2 window. Every later RPC then stalled: the proxy list never appeared,
stop timed out and the next connect hung.

- Cancel the gRPC call itself when a stream subscription is cancelled.
- Skip the bg log listener when the bg client is the fg client.
- Time out the quiet stop before start after 5 s.
- Add a regression test that reproduces the stall in-process._

* Fix(windows): use the reserved Store name Hiddify ProxyVPN for the MSIX. 
  _Partner Center rejected the package because Package/Properties/DisplayName
"Hiddify" is not a name reserved for the product._

* Fix(ci): upload to TestFlight with an Apple ID and fix the Mac App Store pkg. 
  _The TestFlight job now authenticates with a dedicated Apple ID and an
app-specific password (APPLE_UPLOAD_APPLE_ID, APPLE_UPLOAD_APP_PASSWORD)
when those secrets are set, and falls back to the App Store Connect API
key otherwise. Unlike an API key, the Apple ID can be limited to the
Hiddify apps.

App Store Connect rejected the Mac App Store pkg with ITMS-90255: the
LaunchAtLogin helper's Info.plist was owner-only, and its quarantine
attribute shipped as a ._Info.plist file. Both come from the helper's
`defaults write`; the build now fixes the mode and strips the
attributes, and dist.sh refuses to pack such files._

* Refactor Microsoft Store release pipeline. 



## v5.2.1 (2026-10-31)

#### Other

* Fix(release): grant the release workflow the same token permissions as CI. 
  _The narrowed permissions block made softprops/action-gh-release fail with
403 'Resource not accessible by integration' on the v5.2.0 tag run, which
also skipped the TestFlight and VirusTotal jobs. CI calls build.yml with
write-all and creates the draft release fine; the jobs in build.yml keep
their own narrower scopes._

* Fix(build): enable android-aab target in build workflow. 



## v5.2.0 (2026-10-30)

#### New

* Vaydns with scanner and multi resolver. 

#### Fix

* #2392 [iOS] After reopening the app, it shows Disconnected while the VPN tunnel is still connected. 

* Reopen the proxies stream instead of showing an error. 
  _The proxies page turned any failure of its gRPC stream into an error and
showed "Unexpected error" until the page was rebuilt, though the tunnel
kept working. The stream fails whenever its connection drops, e.g. when
iOS suspends the app, and nothing opened it again.

Like the active proxy, the page now keeps its last list, reopens the
stream when it ends (with the same backoff) and when the core is set up
again on resume. Reopening no longer drops the pinned proxy._

* Back off when reopening the active proxy stream keeps failing. 
  _When the core stays unreachable while the tunnel is reported as running,
the stream was reopened every 2 seconds, and each failure is logged as an
error with a stack trace, which floods the in-memory log. The wait now
doubles up to 30 seconds and goes back to 2 seconds once the stream
delivers again or the connection state changes._

* Close the old gRPC channels when the core is set up again on resume. 
  _HiddifyCoreService.init() runs on every resume, and each run opened new
channels to the core without closing the ones they replaced, plus a hello
channel that was never closed. Each stayed connected until its idle
timeout, so switching back to the app often left extra connections open,
on iOS to the VPN extension, which has a tight memory cap. The replaced
channels and the hello channel now shut down gracefully._

* Reopen the active proxy stream after the app returns from the background. 
  _After the phone was locked for a few minutes, or after a while on macOS,
the connection button stayed yellow on "connecting" while the tunnel kept
working. The gRPC stream that carries the active outbound's delay drops
when the app is suspended; its error was turned into an empty outbound
with no delay, and the stream was never opened again because
serviceRunning stays true.

The notifier now drops the failed event, keeps the last outbound, opens
the stream again when it ends, and also rebuilds when the core is set up
again on resume. Stats get the same rebuild._

* Update ConfigOptions to use unblocker mode and license keys; add tests for CoreStatus behavior. 

* Enable Android APK and Linux/Windows builds in CI workflow. 

* Update code signing process and add local signing materials. 

* Issues. 

* Update Android SDK setup to install platform-tools. 

* Leak issue. 

* Check for existence before dropping profile_override column. 

* Update Turkish i18n strings for LAN sharing. 

* Update non-English translations for LAN sharing settings. 

* Correct arrow icon direction in chain quick settings. 

* Resolve ChainTimelineHeader background visibility in light theme. 

* Correct Turkish translation for WARP license required. 

* Add missing required text to fa WARP missingLicense translation. 

* Add confirmation for deep link profile addition to prevent SSRF. 

* Temporarily patch Riverpod lazy build-phase collision on connection status changes. 
  _Temporary hotfix to resolve fatal 'setState() called during build' errors caused by lazy
evaluation of dirty provider dependency chains during high-frequency status transitions.

- Establishes eager evaluation by listening to `activeProxyNotifierProvider` at the root
  container level during bootstrap to resolve dirty state flushes in microtasks.
- Refactors `serviceRunningProvider` and all downstream dependent stream/future
  notifiers to execute synchronously to prevent build-phase timing hops.
- Defers secondary state updates using `Future.microtask()`.

Note: This is a temporary architectural patch to bypass Riverpod's lazy widget evaluation
mechanics under high-frequency stream updates. A full core communication redesign is
recommended for future maintenance to address this natively._

* Liquid Glass icon-launcher setup for iOS and macOS. 

* Get error when the string len of title is less than 3. 

* Set getApplicationDocumentsDirectory as a fallback for getExternalStorageDirectory in Android. 

#### Other

* Fix(build): enable android-aab target in build workflow. 

* Fix(dependencies): upgrade core version to 5.2.0. 

* Feat(settings): use the system's TLS when available. 
  _A switch on macOS, iOS and Windows, on by default, sent to the core as
use-system-tls-engine: connections without a TLS fingerprint use the
system's TLS once it passed the core's check on the device, and look like
Chrome otherwise. English and Persian strings._

* Fix(connection): reconnect when the service mode changes on Windows and Linux. 
  _Switching from proxy or system proxy to VPN while connected cut the
connection on Windows. The mode change was applied as a hot reload to
the core running in the app: VPN mode gives the TUN to the admin service,
so that core got TUN off and system proxy off, removed the system proxy,
and nothing started the VPN service. VPN to proxy reloaded the admin
service with its old settings. A new service mode now disconnects and
connects again, which also asks for admin consent when needed._

* Build(linux): make the AppDir world-readable before appimagetool rebuilds the AppImage. 

* Ci(windows): pass signing credentials to the zip step that runs the fastforge sign hook. 

* Feat(notification): enhance service notification with dynamic updates and improved rendering. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-app. 

* Merge pull request #2418 from veto9292/fix/next-release. 
  _Home proxy card redesign, plain proxy lists from the core_

* Feat(proxy): the proxies page shows a proxy's own chain. 
  _The core no longer joins a proxy's name with its detour, so the proxies
page builds it: "A → B" when a proxy dials through another of the
user's proxies. The app's own hidden ones, such as the unblocker hop,
are left out, so with the unblocker the servers no longer all read
"→ Unblocker"._

* Feat(proxy): Material 3 home proxy card with the chain band. 
  _The card shows how the traffic goes: a band tinted in the chain's color
with the chain type (its menu) and the hop (exit flag with the hop's
badge, name, IP and its own state: a thin loader, then a green check),
above the proxy row (who picked it, the name, IP and protocol).

- the final IP is green; "Final IP" shows once in its place, then the IP
- IPs and flags load with a skeleton and pop in when they arrive
- on narrow screens the hop's name goes first, then the type's label
  shortens; nothing overflows from 320 dp up
- IPCountryFlag takes a corner radius_

* Feat(chain): animated extra security and unblocker icons. 
  _ChainTypeIcon: a shield with an orbiting light for extra security and a
turning key for the unblocker, in each chain's colors (blue with a
Profile hop). The chain page's headers use them; they move only while
their chain is on, and are a still grey icon otherwise._

* Refactor(proxy): one main list for the active proxy and the home card. 
  _The core's main list is now read as one message (OutboundGroupList), so
the chain hop comes from its own field, chain_hop. MainOutboundsNotifier
owns the stream; the active proxy and the new home card data
(ActiveProxyCardData: the server, the group that picked it, the hop)
are derived from it.

The active proxy, whose ping drives the delay indicator, the tray and
the connect haptics, is the hop with extra security (the traffic leaves
through it) and the user's pick otherwise._

* Fix(proxy): a new connection no longer shows the last one's proxies. 
  _The core service keeps the last main proxy list and sends it first to
every new listener. It was never cleared, so after a reconnect the home
card first showed the previous connection's proxies and flags for a
moment. It is now cleared when the core starts._

* Chore(core): update hiddify-core to the plain proxy lists (8e373b4) 
  _hiddify-core#161: each proxy is sent as it is, the active chain hop
comes in OutboundGroupList.chain_hop, and with extra security the core
says connected only once the hop has a ping. Also brings the saved IP of
the previous run no longer being shown (hiddify-sing-box#43).

hcore.proto regenerated alone, as before: OutboundInfo.status,
OutboundGroupList.chain_hop and IsAdminResponse._

* Chore(core): update hiddify-core to the latest main (e89fabc) 

* Feat(preferences): add support for clearing nullable preferences. 

* Docs(windows): record VirusTotal results of the final rebuild. 

* Build(windows): antivirus-clean release assets, native privilege checks, signed packaging. 
  _Fixes the VirusTotal false positives on the Windows Setup, portable zip and MSIX
without changing app logic. Measured result: 0 detections on all three assets.

Packaging and signing
- fastforge targets get --hook-pre=windows/scripts/sign_release_tree.sh when a
  signing backend is configured: fastforge re-runs `flutter build`, which copied
  unsigned plugin DLLs over the signed tree before Inno/MSIX read it.
- configure_windows_signing.ps1 selects Azure Artifact Signing or a PFX,
  patches the MSIX publisher from the certificate, registers the Inno Setup
  sign tool (Setup.exe and the uninstaller are signed by the compiler) and
  warns when the certificate is self-signed. Both scripts end with `exit 0`.
- Setup VERSIONINFO: `publisher_name` (fastforge ignored `publisher`, leaving
  CompanyName empty, which Webroot/Elastic score as a dropper).
- CI: attest build provenance for the Windows assets; the VirusTotal workflow
  writes a per-file detection table to the job summary.

Sandbox / Sigma
- Flutter's ICU table ships as data/icudtl.bin (explicit DartProject paths in
  the runner, CMake install RENAME): sandboxes rundll32 every *.dat in an
  archive, which matched the critical "DLL with spoofed extension" rule.
- Tray icon PNGs stripped of Photoshop XMP metadata (crowdsourced YARA match).

VPN start-up
- The privilege check asks the in-process core (new Core.IsAdmin RPC) instead
  of spawning PowerShell or `id -u`. Regenerated hcore Dart protobuf files.
- HiddifyAdmin.exe (from hiddify-core) is installed next to Hiddify.exe and is
  the only binary that requests UAC.

docs/windows-code-signing.md documents the secrets, the measured VirusTotal
results and why the remaining "Sysmon File Executable Creation" medium is
inherent to every installer._

* Refactor(platform): update SFTP server and SSH host key methods to use NSErrorPointer for error handling. 

* Delete(test): remove fallback tests for DioHttpClient. 

* Test(profile): update warp mode expectation to "warp_auto" for compatibility. 

* Fix(profile): update ChainMode to handle "warp" as "warp_auto" for compatibility. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-app. 

* Merge pull request #2413 from veto9292/fix/next-release. 
  _LAN sharing QR: open the dialog at once, fall back to 127.0.0.1_

* Chore(core): update hiddify-core to the latest main (5fae35d) 

* Chore(core): update hiddify-core to the latest main (84b47e9) 

* Refactor(qr): drop the LAN-only parameters from showQrCode. 
  _Only the profile share uses it now._

* Feat(qr): open the LAN sharing dialog at once and fall back to 127.0.0.1. 
  _The dialog used to wait for the local IP, and when the lookup failed it
showed an error toast instead of opening. Now it opens right away and
looks the IP up while open.

Without a local IP it uses 127.0.0.1, the answer the core already gives
when this device has no local network. A failed lookup, or one that
takes over 10 seconds, gets the same. That address works only on this
device, so the QR spot says so instead of showing a code (the device
that scans it would reach itself), the proxy is named "Localhost only"
instead of "LAN only", and the copy buttons keep working for other apps
here. The copied link now carries the proxy's name, as the QR code does._

* Chore(l10n): carry the LAN sharing 127.0.0.1 texts into the ten locales. 

* Feat(i18n): texts for LAN sharing on 127.0.0.1. 
  _Adds the "This device only" title and its line for the QR spot, and
shortens the dialog subtitle to "SOCKS5 proxy". Drops the old LAN IP
error text, which nothing shows any more._

* Refactor(platform): update SFTP server and SSH host key methods to throw exceptions and add useProcFS method. 

* Refactor(platform): update SFTP server and SSH host key methods to return error pointers instead of throwing exceptions. 

* Feat(windows): implement service management in installer and add script for signing artifacts. 

* Feat(build): enhance Windows build process with artifact signing and packaging. 

* Merge pull request #2405 from veto9292/fix/next-release. 
  _Android first connect, connect button and DMG fixes, analyzer cleanup_

* Chore(core): clear the analyzer infos in the gRPC identity and core service. 
  _The identity generator is a factory constructor, the stop wait drops a default
argument, and the core info subscription is cancelled through its field._

* Chore(http): drop two unneeded this. qualifiers. 

* Fix(windows): make the taskbar status dot smaller and lighter. 
  _The dot filled the whole 16 px overlay with a 2 px white ring and hid
much of the app icon. It is now a smaller dot with a 1 px ring, pinned
to the top-right corner where Windows 11 draws the overlay._

* Fix(home): keep the H in one piece while the bars light up. 
  _The H's crossbar took the short bar's shade, so it ended in a hard edge at the
tall bar. It now fades from the short bar's shade into the tall bar's. The wave
also wraps round smoothly: the dot's light no longer cuts off at the end of
each round._

* Fix(home): keep the radar out of the connect button's logo. 
  _While connecting, the faded bars let the radar show through them. The logo
now keeps the button's white under it._

* Fix(core): cancel the mobile status listener on dispose. 

* Chore(core): clear the analyzer infos in the desktop, macOS and mTLS code. 
  _The control secret is late instead of nullable, the snapshot method drops an
unneeded async, and SecurityContext drops a default argument._

* Refactor(proxy): make the IP info parsers factory constructors. 

* Chore: remove two unused imports. 

* Chore(claude): remove CLAUDE.md and the writing rules. 
  _The project instructions and the Material writing rules now live in
personal Claude Code skills outside the repository._

* Fix(android): wait once for the start status instead of polling it. 
  _The start wait polled the status 20 times and its `break` left only the
switch, so every connect waited ~4 s even after the service was up. It now
waits once for the first status that settles the start: started, or stopped
with an alert, within 20 s.

The status stream is now created once. setup runs again on every resume,
including the one right after the VPN dialog closes, and replaced it; a wait
on the old stream never saw "started" and ran into the timeout._

* Fix(macos): show the DMG background steps in English and Persian. 

* Fix(android): answer the start call only after the permission dialogs. 
  _On a fresh install the start call returned at once, while Android was still
showing the notification and VPN permission dialogs. The app's 20 s wait for
the service ran out behind them, so the first connect failed with "starting
background core...", and the service started later with nobody waiting.

startService now waits until every dialog is answered and returns whether the
service was asked to start; a refusal returns false and sends its alert._

* Fix(macos): show the quarantine steps in order on the DMG background. 
  _Users opened Hiddify before removing the quarantine flag and got the
"App is damaged" error (#2193). The background now lists the steps in
the order to follow them._

* Feat(http_client): fix user agent handling in DioHttpClient and corresponding tests. 

* Feat(proxy):refactor the whole connection diagarm in ios and android enhance connection state handling and UI updates. 
  _- Updated ActiveProxyFooter to clear held proxies on new Connecting state.
- Modified ActiveProxyDelayIndicator to consider NoAvailableProxies as connected.
- Adjusted ProxiesOverviewNotifier to return null on service not running instead of an error.
- Improved ProxiesOverviewPage to display appropriate messages based on service status.
- Refactored SystemTrayNotifier to handle new connection states and update tray icon accordingly.
- Introduced GrpcClientIdentity for managing client certificates in mTLS.
- Enhanced CoreInterfaceMobile to utilize GrpcClientIdentity for secure connections.
- Updated core status handling in HiddifyCoreService to reflect new states like WAITING and NO_AVAILABLE_PROXIES.
- Added new CoreStatus variants for better state representation in the application._

* Chore: update CI workflow for asset naming and target handling. 

* Refactor: enhance active proxy components and desktop status handling. 
  _- Updated ActiveProxyFooter to utilize hooks for managing proxy state during connection transitions.
- Improved ActiveProxyDelayIndicator to handle connection status more effectively and reserve space during loading.
- Modified ActiveProxyNotifier to emit an empty outbound on disconnect to prevent stale UI states.
- Refactored DesktopStatusBadge to support multiple connection states (none, error, ok) for better visual feedback on macOS and Windows.
- Adjusted SystemTrayNotifier to update the tray icon based on the new badge statuses, ensuring accurate representation of connection state._

* Chore: update release message and CI scripts for asset handling. 
  _- Replaced the fill_vt_sha256.py script with prepare_release_notes.py to streamline the generation of release notes.
- Enhanced the release message format to include a structured downloads table with VirusTotal badges.
- Updated CI workflows to ensure proper asset management and cache busting for VirusTotal badge images._

* Feat: implement desktop status badge for connection state. 
  _- Added DesktopStatusBadge class to manage dock/taskbar status indicators for connected states on macOS and Windows.
- Integrated badge updates into SystemTrayNotifier to reflect connection status visually.
- Enhanced tooltip handling to avoid displaying text badges when disconnected, ensuring a cleaner UI experience._

* Chore: add ole32.lib to Windows runner dependencies. 

* Feat: add desktop status overlay for connected state. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-app. 

* Remove stale bot; issue triage is now handled manually. 

* Chore: implement admin background service support for Windows/Linux. 
  _- Added new RPC methods to the core service for managing elevated admin background services.
- Introduced dialogs for user consent regarding admin permissions for VPN and proxy features.
- Updated connection logic to handle admin service requirements and preferences.
- Enhanced profile management to include user preferences for admin service usage.
- Refactored related components to improve clarity and maintainability._

* Chore: refactor macOS App Store upload process. 

* Chore: update release message and CI scripts for macOS and iOS. 
  _- Enhanced the release message to include additional macOS App Store assets.
- Improved the fill_vt_sha256.py script to generate a SHA-256 checksum table for assets.
- Updated CI workflows to handle errors more gracefully and ensure proper asset collection for VirusTotal scans._

* Chore: enhance macOS App Store build process. 

* Chore: enhance macOS App Store build workflow. 
  _- Added TARGET_NAME_macos_appstore_pkg to build configuration for macOS App Store package.
- Improved artifact handling by copying the macOS App Store package to the output directory.
- Updated comments for clarity regarding artifact uploads and error handling in the CI workflow._

* Chore: update build scripts and configurations for iOS and macOS. 
  _- Added PrivacyInfo.xcprivacy to the Resources build phase in the Xcode project to ensure proper inclusion in the app bundle.
- Enhanced validation scripts to check for the presence of PrivacyInfo.xcprivacy in both the main app and the packet tunnel extension.
- Updated Makefile comments for clarity regarding CI build processes for the Mac App Store._

* Chore: update iOS build configurations for manual signing and improve macOS App Store workflow. 
  _- Changed code signing style to Manual and updated provisioning profile specifier in Xcode project files.
- Enhanced macOS build workflow to ensure proper artifact uploads and error handling for Apple Distribution identity.
- Updated exportOptions.plist to correct provisioning profile references._

* Refactor: streamline macOS build workflow and improve provisioning profile handling. 

* Feat: add macOS App Store installation dependencies to Makefile. 

* Feat: update macOS build process and enhance core integration. 

* Feat: update .gitignore and enhance desktop mTLS smoke test. 

* Feat: improve animation rendering. 

* Feat: update connection notifier to reflect disconnecting state. 
  _- Modified the _disconnect method in ConnectionNotifier to set the state to Disconnecting when a disconnect action is initiated.
- Added comments to clarify the behavior of the connection state during the disconnect process._

* Feat: enhance IP information handling with custom `ipinfo-url` support. 
  _- Updated `ProfileParser` to include `ipinfo-url` in allowed override configurations and populated headers.
- Modified `IpInfoNotifier` to utilize a custom IP information URL from headers when available.
- Enhanced `ProxyRepository` to accept a custom `ipinfo-url` for fetching IP information.
- Added flexible parsing for various IP information JSON structures to accommodate custom endpoints.
- Introduced tests for new IP information parsing logic and validation of `ipinfo-url` handling._

* Feat: implement mTLS support for gRPC connections. 
  _- Updated hiddify-core submodule to the latest commit for mTLS functionality.
- Added new test cases for mTLS handshake in both Android and iOS environments.
- Enhanced MethodHandler to register client certificates for secure connections.
- Integrated mTLS setup in CoreInterface for mobile and desktop platforms.
- Introduced new assets (client certificate and key) for testing mTLS functionality.
- Updated build.gradle and other configurations to support new dependencies for testing._

* Feat: enhance release notes with VirusTotal integration and SHA-256 digest automation. 
  _- Added VirusTotal status badges and download counts to the release message template.
- Introduced a new script to replace placeholders with actual SHA-256 digests of release assets.
- Updated GitHub Actions workflows to automate the generation of release notes with VirusTotal links and asset information._

* Feat: integrate VirusTotal scanning into release workflow. 
  _- Added a new workflow for VirusTotal scanning of release assets.
- Implemented two jobs: virustotal-draft for draft releases and virustotal-release for non-draft releases.
- Enhanced build.yml to include VirusTotal scanning steps and permissions.
- Created virustotal_scan.yml to handle the scanning process and update release notes with scan results._

* Feat: add CoreInterfaceDesktopTun for VPN management on Windows and Linux. 
  _- Introduced CoreInterfaceDesktopTun to manage VPN connections using gRPC.
- Implemented snapshotVpnConfiguration for handling local file references in VPN profiles.
- Updated CoreInterfaceMacOS to utilize snapshotVpnConfiguration for configuration management.
- Enhanced TunnelServiceController to ensure service readiness and manage build IDs.
- Updated core interface wrapper to support the new desktop tunnel interface._

* Chore: hiddify-tunnel-service in macos. 
  _- Updated hiddify-core submodule to the latest commit.
- Changed cache dependency path in GitHub Actions build workflow to point to hiddify-core/go.sum.
- Enhanced TunnelStartRequest in tunnel.proto to include additional fields for configuration.
- Removed unused NetworkExtensionCore files and adjusted macOS build scripts accordingly.
- Updated TunnelServiceController to manage VPN service state and configuration more effectively._

* Feat: Implement VPN service management for Mac App Store and Developer ID builds. 
  _- Added support for running the VPN through a bundled hiddify-core library with administrator rights.
- Introduced AppStore.entitlements for sandboxing and network extension capabilities.
- Created AppStore.xcconfig for Mac App Store build configurations.
- Updated NetworkExtension configurations to differentiate between app extension and system extension.
- Added Unsigned.xcconfig for builds without Developer ID, utilizing hiddify-core's tunnel service.
- Enhanced Info.plist to include new keys for tunnel kind and application category.
- Developed TunnelServiceController to manage VPN service installation and state.
- Implemented install and uninstall scripts for the VPN service.
- Updated build scripts to handle different distribution modes (unsigned, developer-id, app-store).
- Removed obsolete prepare-tunnel-source.sh script and adjusted source handling in build scripts._

* Feat: update GitHub Actions permissions for release workflow. 

* Feat(macos): adopt latest changes for macos no root vpn. 

* Merge pull request #2354: run the macOS VPN in a packet tunnel system extension. 
  _Conflicts in startup_connection.dart and hiddify_core_service.dart: both sides
kept. When the extension manages the core, its own start, stop and status path
runs first; otherwise the start/stop cancellation and status listener numbering
from main apply._

* Chore: merge upstream main into macOS network extension branch. 
  _Preserve the macOS managed VPN lifecycle while adopting upstream logging and dependency changes. Avoid restarting a tunnel already restored by macOS on app startup._

* Fix(macos): Change user-visible bundle display name to more user friendly. 

* Fix(macos): support universal Flutter builds with Apple lipo. 

* Fix(macos): make signing errors self-contained. 

* Refactor(macos): adopt shared extension provider. 

* Fix(macos): resolve VPN resources from the core working directory. 

* Fix(macos): restore process lookup in VPN mode. 

* Chore: remove unnecessary MD file. 

* Chore: clean lint and whitespace in touched code. 

* Fix(macos): prepare signed releases for notarization. 

* Fix(macos): disable saved VPN before changing engines. 

* Chore(macos): isolate local VPN testing and configure release signing. 

* Fix(macos): present VPN extension approval as a permission prompt. 

* Feat(macos): run VPN in a packet tunnel system extension. 

* Feat(connection): update EclipseLook states to include stopping and adjust animation logic. 

* Fix(dialogs): streamline focus node initialization and improve markdown link handling. 

* Feat(home): show the traffic as an eclipse round the connect button. 
  _The button is a white disc that curves at its edge; while connected, download
glows sun yellow and upload plasma blue behind it, reaching further as more
flows. A failed connection shows a badge that opens the error. The home page
background lightens a little round the button._

* Feat(connection): improve connection handling and add cancellation logic. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-app. 

* Merge pull request #2382 from saeed-jalilian/fix/proxies-list-recovers. 
  _Fix "Unexpected error" on the Proxies page after the app returns from the background_

* Merge pull request #2386 from veto9292/fix/pre-release. 
  _feat: QR code from image, http2 cancel fix, bump hiddify-core_

* Chore(l10n): carry the QR code texts into the ten locales. 

* Feat(profile): read a QR code from an image in the scanner dialog. 

* Feat(i18n): rename the scan button to QR code and add the no-QR-in-image text. 

* Fix(deps): use http2 3.1.0 so a cancelled call no longer drops the core connection. 
  _With http2 2.3.1, when the app cancels a gRPC call just as the core answers
it, the late answer makes the client close the whole connection
(dart-lang/http#1799). Every call on it fails, including the status
listener the connect button relies on. The app's own listener re-opening
already triggers it: the logs show 90 such drops on Windows and 2 on
Android.

http2 3.1.0 fixes this, but grpc still allows only 2.x, so the version is
overridden until grpc allows 3.x._

* Chore(dev): allow flutter_driver in profile builds. 
  _The iPhone build running on a Mac only starts as a profile build, so the
driver was never available there. It stays behind the driver flag, which
still costs the real keyboard, and stays out of release builds._

* Merge remote-tracking branch 'upstream/main' into fix/pre-release. 

* Feat(vpn): add always-on VPN functionality and UI toggle. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-app. 

* Merge pull request #2367 from veto9292/fix/pre-release. 
  _Pre-release fixes_

* Fix(home): stop the connect spinner from throwing duplicate keys. 
  _The spinner sat in an AnimatedSwitcher, which keeps an outgoing child on
screen for its 300 ms fade. When the state flipped twice within that time,
as a hot restart while connected did, two unkeyed empty boxes faded out
together with the same key and Flutter threw "Duplicate keys found". The
spinner is now one child that fades with AnimatedOpacity, and its
animation stops while hidden._

* Chore(l10n): carry the balancer strategy texts into the ten locales. 

* Feat(routing): describe the balancer strategy for a few seconds after a pick. 

* Feat(i18n): add the text describing each balancer strategy. 

* Test(proxy): cover the pinned proxy row. 

* Fix(proxy): keep the picked proxy in the row the user tapped. 
  _A new ping re-sorted the proxies page right after a tap, so the proxy the
user had just picked could jump, often to the end of the list. It now
stays in the row it was tapped in while the rest sorts around it, as long
as it is the main group's choice. Picking a group such as lowest pins
that row, not the proxy the group picks. A new connection or sort clears
the pin._

* Test(proxy): cover a failed proxy switch. 

* Chore(l10n): carry the failed proxy switch text into the ten locales. 

* Fix(proxy): tell the user when switching to a proxy fails. 
  _A failed switch threw from the tap handler, where nothing caught it: the
app logged an uncaught error and the tap looked ignored. It now shows an
error SnackBar, "Couldn't switch to this proxy. Try again."_

* Feat(i18n): add the text for a failed proxy switch. 

* Test(rules): cover the built-in rules. 
  _Test file only, no app code changes, so it needs no close review.
It checks the built-in rules' order, switches, region changes, reset
and import, and how the routing page shows them._

* Fix(profile): keep the config editor's type dropdown from crashing on unknown values. 
  _Add awg to the endpoint types, and show any value the list doesn't know as
an extra item instead of tripping DropdownButton's assertion._

* Feat(logs): keep the category filter across runs. 
  _Same as the level filter: the category filter is saved as the
log-filter-category preference, the page opens on it, and picking a
category saves it. "All" is saved as an empty string and stays the
default._

* Feat(logs): keep the level filter across runs. 
  _The logs page's level filter went back to warn on every run, and on a
phone also every time the page was closed, since the page's state is
dropped with it. It is now saved as the log-filter-level preference:
the page opens on the saved level, and picking a level saves it. warn
stays the default._

* Fix(android): keep the VPN service's platform interface when the front core restarts. 
  _The core keeps one platform interface per process, and the front
core's setup passed null. After the front core was closed on pause and
set up again, the running VPN service lost its link to Android's
VpnService, and the next in-place restart (profile update or switch)
failed with "open /dev/tun: permission denied", leaving a dead tunnel
that Android still showed as connected.

BoxService now records its platform interface while it runs, and the
front core's setup passes that one instead of null._

* Fix(app): stop the front core on pause only, not on inactive. 
  _The lifecycle state came from useAppLifecycleState, which reports a
change only when the widget rebuilds, and no frame is drawn once the
app is in the background. On Android "paused" often never arrived, so
the front core was closed on "inactive" instead, which also fires for
a dialog or the notification shade.

The state now comes from AppLifecycleListener, which the engine calls
directly: "paused" closes the front core, "resumed" sets it up again,
and "inactive" does nothing. The state at startup is still handled
once, as before._

* Fix(profile): stop the add when an inner link download is canceled. 
  _Cancelling used to write "null" lines and carry on. It now returns
ProfileFailure.cancelByUser and leaves the file unwritten._

* Fix(profile): keep HTTP proxy lines and log failed inner links. 
  _A line counts as a subscription link only when its URL has a path.
HTTP proxy links have none, so they stay as they are instead of being
downloaded and lost. A subscription link that fails to download is
dropped and logged with its host only, since the URL carries a token._

* Fix(profile): drop the Windows line ending from inner links. 
  _The trailing \r went into the request URL, so the download failed._

* Fix(profile): find inner links in base64 subscriptions. 
  _Decode the file before looking for links. A base64 file without links
is still left as it is._

* Fix(profile): keep lines that are not links untouched. 
  _The expander trimmed every line, which removed YAML indentation._

* Refactor(profile): rebuild the inner link expander as text in, text out. 
  _Replace expandRemoteLinesInParallel with expandLinks and
_expandLinksInFile. They now run after the headers are read, in
addLocal, addRemote and updateRemote. A file with no links is no longer
rewritten, so indented Clash YAML stays intact, and links are fetched
into memory instead of side files that were never deleted._

* Feat(http): let DioHttpClient.get return the body as text. 
  _Add an optional responseType to get(). Callers that leave it out keep
Dio's default JSON decoding._

* Test(profile): cover the temp file cleanup. 
  _Check that adding, a failed add, updating and an offline update each
leave no <id>.tmp.json behind, and that the file still exists while
the config is validated._

* Fix(profile): delete the temp file after adding or updating a profile. 
  _upsertRemote and offlineUpdate returned a lazy TaskEither from inside
try/finally, so finally ran before the task wrote <id>.tmp.json, and
the file was never deleted. Run the task inside the try instead, so
the file is deleted after the task, whether it succeeds or fails._

* Test(profile): cover the shared subscription link. 
  _Check that a non-default port, userinfo, path and query survive, that
the old fragment is kept when no name is given, and that the name is
percent-encoded into the fragment._

* Fix(profile): keep the port in the shared subscription link. 
  _The link was rebuilt from scheme, host, path, query and fragment only,
so an explicit port (https://panel.example.com:2053/sub) fell back to
the default one and the shared URL or QR pointed at the wrong server.
Userinfo was dropped the same way.

Replace only the fragment on the parsed Uri instead. This also stops
adding an empty "#" when the link has no fragment and no name is given._

* Feat(notification): pause the SnackBar timer on hover. 
  _The pointer on a SnackBar stops its close timer, as on the toast;
leaving starts it again with the full time. SnackBar's own timer can't
stop, so it is turned off and a timer in the content closes it. That
timer starts when the SnackBar is first drawn, so one raised in the
background still shows, then closes._

* Chore(l10n): carry the applying-changes text into the ten locales. 
  _Persian is re-translated from the new English; the other nine get the key for
the first time. Each follows its locale's wording of "Reconnecting to apply
changes…"._

* Fix(i18n): call the hot reload state "Applying changes…" 
  _"Hot reloading" is developer jargon on a user-facing label. "Applying
changes…" says what happens and matches "Reconnecting to apply changes…"._

* Fix(proxy): stop the active proxy type from overflowing its card. 

* Build(deps): remove toastification. 
  _Its two helper packages, equatable and pausable_timer, leave the lock
file with it._

* Chore(notification): delete the toast hover workaround and its test. 
  _ToastHoverPause only stood in for toastification's pauseOnHover, which
broke the mouse tracker when a toast closed under the pointer. Nothing
uses it now._

* Refactor(app): remove ToastificationWrapper. 
  _Nothing shows a toast anymore._

* Refactor: replace CustomToast with InAppNotificationController. 
  _CustomToast showed the same message as the controller, only from a
widget's context and without an action. Its two uses, the About page's
update check and choosing a profile, now call the controller. Its unused
toast widget goes with it._

* Feat(notification): show a close button on hover in SnackBars. 
  _A SnackBar without an action shows a close button while the pointer is
over it, as the toast did. Hidden, the button keeps its room so the text
doesn't move, but it can't be pressed or reached by a screen reader._

* Feat(notification): round SnackBars and space them like the toast. 
  _Corners of 12 instead of 4, and the toast's spacing: 16 before the icon,
10 between the icon and the text, and a minimum height of 40. Text of
several lines keeps room above and below it._

* Feat(notification): give SnackBars a type icon and medium text. 
  _Each message shows the icon and color of its type, as the toast did: a
green check for success, a red cross for an error, a blue info icon. The
text is medium weight, like the toast's title, instead of regular._

* Feat(notification): show in-app messages as SnackBars. 
  _toastification starts a toast's close timer before the toast is drawn.
A toast raised while the app was in the background drew no frames, so
its timer ran out first and the toast stayed on screen for good. A
SnackBar starts its timer only once it is fully on screen.

InAppNotificationController now shows a floating SnackBar through the
app's ScaffoldMessenger. A new one replaces the one on screen. It closes
after 4 s, or 8 s with an action, is at most 480 wide, and sits 92 above
the bottom on a phone, clear of the bottom bar, and 16 elsewhere._

* Feat(notification): add a SnackBar layer above every screen. 
  _A Scaffold around the Navigator, so a SnackBar can show above every
route: a dialog or a bottom sheet can't cover it. A ScaffoldMessenger
shows a SnackBar only on the outermost of its Scaffolds, and the pages'
Scaffolds sit inside this one.

The pages get the app's MediaQuery unchanged. The layer's own MediaQuery
has no top padding, since on iOS a Scaffold puts a status bar tap target
there, over the pages' own. It counts the keyboard as bottom padding, so
a floating SnackBar stays above it. Nothing shows a SnackBar here yet._

* Feat(profile): import a zip as one profile named after it. 
  _A zip used to become one profile per file. The files are now merged
into one text, with a line of #=== between them, and added as a single
profile named after the zip file. The core reads the #=== line as a
comment, so it ends one config and starts the next, and it skips a
file it cannot read.

readZipText replaces readZipTexts: it returns the merged text, or an
empty string when the bytes are not a zip or no file could be read.
addArchive makes one addLocal call and takes the profile name._

* Refactor(utils): remove the unused BottomSheetPage. 
  _Left over from when bottom sheets were go_router pages. The sheets open
through BottomSheetsNotifier now._

* Fix(router): label the dim layer behind bottom sheets for screen readers. 
  _BottomSheetsNotifier built its ModalBottomSheetRoute by hand. That skips the
barrier label and tap hint showModalBottomSheet adds, so screen readers found
the dim layer behind every sheet without a name. Open the sheets with
showModalBottomSheet on the root navigator instead; they look and close the same._

* Fix(settings): apply a setting changed back after a hot reload. 
  _The listener read the running options snapshot once, in build(). A restart
rebuilt the notifier through the status change; a hot reload keeps the status
connected, so the snapshot went stale and changing a setting back was skipped.
It is now read on every change._

* Feat(home): show the hot reloading look on the connect button. 
  _A new _Look, hotReloading: "Hot reloading…" label, the yellow of noPing, the
connected image, and the tap off while the core applies the config. It comes
before the ping checks. Same behaviour as upstream's version, rebuilt on _Look._

* Feat(profile): accept zip files in the file import. 
  _The picker now lists .zip as well. A picked zip goes to addArchive, and
every other file takes the same path as before._

* Feat(profile): add one profile per file of a zip. 
  _addArchive reads a zip with readZipTexts and adds each file through
addLocal, named after the file, so the core decides which files are
valid configs. Files the core rejects are skipped. The add fails, with
the first failure, only when no file could be added._

* Feat(utils): read the files of a zip as text. 
  _readZipTexts turns the bytes of a zip into a list of (name, text), one
per file, and never looks at what a file contains. It skips folders,
the __MACOSX folder and ._ files that macOS adds when it zips a folder,
and files over 256 KB. The name is the file name without its
extension. Bytes that are not a zip give an empty list._

* Build(deps): declare archive as a direct dependency. 
  _The package was already in the lockfile, pulled in by another package.
The profile import is about to read zip files with it, so the app now
declares it. The resolved version stays 4.0.4._

* Merge upstream/main into fix/pre-release. 
  _Upstream's hot reload (1839ecf6) and the v5.0.0 beta bump (98387fe9).

connection_button.dart keeps this branch's version. Upstream edited the old
per-parameter switches that the _Look refactor removed, so the hot reloading
look is added to _Look in the next commit._

* Fix(profile): show the bulk update toast only for manual runs. 
  _The periodic background update no longer pops a toast every time it
refreshes profiles; only the user-triggered update reports its result._

* Refactor(connection): tidy the checks on a failed core start. 
  _The message is read once before the first check, an empty message
gets its own check instead of a ternary at the end, each check has
one comment, and the commented-out leftovers are gone. The failure
returned for every input is unchanged._

* Chore(l10n): carry the VPN dialog texts into the ten locales. 

* Feat(connection): explain a failed start when another VPN holds the TUN. 
  _The core gives its TUN adapter the fixed address 172.19.0.1. When
another adapter already has it, Windows answers "The object already
exists" and the dialog showed that raw text. The failure now maps to
its own dialog, "Another VPN is active"._

* Fix(i18n): shorten the administrator warning for VPN mode. 
  _The title already names the cause, so the message now gives the
effect and the fix in one line, like the other-VPN dialog._

* Feat(i18n): texts for the dialog when another VPN holds the TUN. 

* Fix(connection): show the core's text when a start fails. 
  _Until February 2026 the dialog for a failed core start showed the
core's message. A type change replaced it with a fixed line, so the
reason stayed in the log. The core's message is back in the dialog,
and the fixed line stays for a core that sends none._

* Fix(connection): warn when VPN mode needs administrator rights. 
  _The warning, its text and the MissingPrivilege failure exist, but
nothing has built the failure since the app-side check went away in
2024. The core's own start error now decides: when it says Windows
denied access to the TUN adapter, the start fails with
MissingPrivilege._

* Fix(connection): open the failed-connect dialog in debug builds. 
  _A failed start sends the core restart signal, which marks the notifier
out of date until the next frame. The failure handler then asked
Riverpod for the dialog, and debug builds refuse that, so no dialog
opened. The dialog, the translations and startedByUser are now read
before the connect starts._

* Feat(home): ring, ripple and error text for the connect button. 
  _The colors stay. The colored glow gives way to the standard level 3
elevation, and the shrink and blur while busy give way to a ring that
spins around the button while it connects or disconnects. One ripple
marks a connect the user waited for, loading dims the logo, and a
failure reads "Couldn't connect" with "Tap to try again" below._

* Fix(home): show a failed start as a failure on the connect button. 
  _The core reports a failed start as disconnected with the failure
attached, and the button showed it as a plain "Tap to connect". It now
shows the error look until the next tap or status._

* Fix(home): keep the connect button's look while the status reloads. 
  _After every core start the connection status rebuilds, and Riverpod
marks it as reloading: AsyncLoading, still carrying the last value. The
button matched settled data only, so it flashed its loading look in the
middle of a connect. It now reads the last value; an error is checked
first because it carries an old value too._

* Fix(connection): set a failed connect's error before showing its dialog. 
  _The error was set only after the dialog closed. A status the core sent
while it was open, such as a late Started, was then overwritten, and
the button showed an error over a working tunnel. Set first, a later
status wins, and nothing after it can leave the connect hanging._

* Fix(connection): report Connecting from the first step of a connect. 
  _The core reports Starting only once the config is built, about a
second after the tap, so the app still showed Disconnected in between.
The notifier now marks itself connecting as soon as a connect starts._

* Chore(l10n): carry the failed-connect texts into the ten locales. 

* Feat(i18n): texts for a failed connect on the connect button. 

* Fix(home): stop at Add profile when there is no profile to connect. 
  _With no active profile, a tap showed the dialog, opened Add profile and
then went on to connect: it could show the experimental notice over the
sheet, vibrated, and saved startedByUser as true before the connect
step gave up. On desktop that flag made the next launch connect by
itself once a profile was added._

* Refactor(home): derive the connect button's look in one place. 
  _One function now turns the core's status and the active server's ping
into the button's look; label, color and image all read from it. A
tunnel with no ping yet still looks like connecting, so one wait has
one look, and a ping timeout says Connected. Loading no longer looks
like an error.

The ping is read without Riverpod's previous value. After a
disconnect that value is the last session's ping, which made the next
connection look up before its own ping answered.

The reconnect branch, the secure label and the unused values are gone:
the reconnect flag only ever held false, and the provider behind it
stays alive through ConnectionWrapper._

* Fix(qr): center the password eye and even out tile padding. 
  _The eye now sits at the tile's end, centered top to bottom, instead of
in the value's row. Tiles get the same 12 dp on both sides; the eye's
own padding lines it up with that._

* Feat(qr): confirm a copy in place instead of with a toast. 
  _Tapping a tile, or the copy-full-link button, swaps its label for a
green "Copied" for a moment. The hidden text keeps its size, so
nothing around it shifts._

* Chore(l10n): carry the QR dialog "Copied" text into the ten locales. 

* Feat(i18n): a "Copied" text for the QR dialog. 

* Feat(qr): Material 3 QR dialog with copyable LAN proxy details. 
  _The QR dialog is now a standard Material 3 dialog: the code on a white
card with the app logo, a title and subtitle, and a copy-full-link
button. For LAN sharing it also lists IP, port, username and password
as tiles that copy themselves on tap; revealing the password gives
each credential its own full-width row.

The sharing row in settings and quick settings keeps its switch and
gets a QR button beside it, replacing the two buttons that sat under
the row._

* Chore(l10n): carry the QR dialog texts into the ten locales. 

* Feat(i18n): English texts for the new QR dialog. 
  _Adds the dialog's copy-full-link button, its IP, port, username and
password labels, the show/hide password tooltips, and the LAN sharing
subtitle. Drops the old "Copy link" key, which the sharing row no
longer uses._

* Chore(l10n): carry the shorter built-in rule titles into the ten locales. 

* Feat(i18n): shorter titles for two built-in rules. 
  _"Bypass LAN" and "Block ads and malware" fit beside the Built-in tag._

* Feat(rules): a lock marks built-in rules after their name. 
  _The Built-in word moves from the outbound line to the end of the
name, after a lock, both in the accent color, and always shows whole._

* Feat(rules): keep a rule's name on one line. 
  _A long name ends in an ellipsis instead of making its tile taller._

* Feat(routing): a mode change turns auto selection off. 
  _As with a region change, the old mode's auto picks go and the user's
own picks stay; the new mode's list isn't applied by itself. Auto
selection still comes on when App-based routing is turned on, until
the user turns it off by hand._

* Style(connection): end two files with a newline. 
  _flutter analyze reported eol_at_end_of_file for both._

* Merge pull request #2369 from xNOTHlNGx/fix/fix-profile-name-after-edit. 
  _fix(profile): preserve profile names after config edits_

* Test(profile): verify renamed profiles persist across edits. 

* Test(profile): cover name preservation across protocols. 

* Fix(profile): preserve imported name after config edits. 

* Merge pull request #2377 from saeed-jalilian/fix/stuck-connecting-after-resume. 
  _Fix status stuck on "connecting" after the app returns from the background_

* Feat: add Profile.xcconfig and update project settings for new configuration. 

* V5.0.0 beta. 

* Feat(hot-reload): implement hot reload functionality for core configuration. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-app. 

* Merge pull request #2365 from veto9292/feat/preset-rules. 

* Merge upstream/main into feat/preset-rules. 
  _Conflicts:
- .gitignore: this branch drops the aider entries; upstream adds the
  local signing material. Both kept.
- analysis_options.yaml: both sides' analyzer excludes kept.
- Makefile: upstream's portable zip (7z, or Compress-Archive) from
  #2359, which fixes the same thing as this branch's tar.exe line.
- hiddify-core: upstream's e5b8ef2, which already contains db74dfc.
- profile_parser_test.dart: both new test groups kept._

* Fix(routing): the region chip leaves the direct DNS server alone. 
  _The old region picker never reset it: its handler never ran. So the
chip doesn't either._

* Fix(rules): rule chips keep their tint with dynamic colors. 
  _dynamic_color 1.7 leaves surfaceContainerHighest unset, so it falls
back to the page color and the chips disappear. Until the Flutter
upgrade, they use surfaceVariant, the same tone._

* Fix(toast): alert toasts start on the reading side. 
  _They were pinned to the bottom left, which in Persian and Arabic is
the end of the line._

* Refactor(routing): build the rules menu when it opens. 
  _The menu no longer has a short form for an empty list, so its items
are built in its itemBuilder instead of on every rules change, and the
two export items use plain tear-offs like the others._

* Fix(routing): sharp app logos at any screen density. 
  _The logos on the routing page and in the share sheet were decoded for
a 2x screen, so most phones scaled them up and blurred them._

* Fix(routing): count the days since an update across clock changes. 
  _The days between two midnights were counted in whole days, so a
23-hour day at a clock change turned yesterday into today._

* Fix(routing): the region chip resets DNS even if the page closes. 
  _The chip read the DNS setting after waiting for the region to save,
when the page may already be gone. It now takes it before the wait._

* Fix(rules): a new install gets the default rule order. 
  _The intro sets the region after the rules load with region Other, so
the region rule was added on top, above Block ads, while Reset puts it
last. A list that was never saved is the default list, so it is now
rebuilt in the default order._

* Refactor(rules): one set tracks the built-in rules still missing. 
  _The allowed built-ins, the ones found and the checks between them
become one ordered set: a built-in seen for the first time is crossed
off, and what's left goes first. Same behavior._

* Refactor(rules): save the rules without sorting them again. 
  _Every change renumbers the list or keeps each rule in its place, so
the list is always in order. The sort also changed the state in place._

* Fix(rules): Proxy only with no apps keeps every app in the VPN. 
  _With an empty Proxy only list, Android lets every app into the VPN,
but the package picker marked every app as outside it, and every
picked one as a rule that won't apply._

* Fix(routing): importing app lists replaces them. 
  _The flags were cleared through a cascade, which kept the column as it
was, so an import merged into the current lists although its dialog
says it replaces them. Auto picks stay, as before._

* Fix(routing): auto selection's loading bar waits for every run. 
  _A mode change can start a run while another still loads. The first
one to end hid the bar and brought back the switch while the other
was still loading._

* Refactor(routing): fewer hops in App-based routing. 
  _The region listener needs no checks: it only fires on a change. The
list page restores the removed auto picks through the data source it
already uses for Undo, so AppBasedRouting no longer passes it along._

* Refactor(routing): auto selection fetches only what it's asked for. 
  _Its one caller always passes the mode and the region, so they are
required, and the unused include/exclude getters, result helpers and
preference fallbacks are gone._

* Fix(routing): the app list survives being rebuilt. 
  _AppList copied its family argument into a late final field in build,
so a second build threw, and its exports watched the translations,
which rebuilds it on a language change. It now uses the generated
mode, and the exports read the translations._

* Refactor(routing): drop the last-update clear that never ran. 
  _Writing null to that preference fails and only logs a warning, so the
date was never cleared. Nothing reads it while auto selection is off,
and turning it on writes a new one._

* Fix(routing): a mode whose list fails leaves auto selection off. 
  _A mode change cleared only the old mode's auto picks, so when the new
mode's list failed to load, auto selection still showed on with no
picks, and Share counted the user's own apps as added. It now turns
auto selection off first, and a list that loads turns it back on._

* Fix(routing): skip an auto selection list that loaded too late. 
  _The region or the mode can change while a list loads, and that change
already settled auto selection. A list that arrives after it is
dropped instead of bringing back the old region's or mode's picks._

* Feat(routing): auto selection row under App-based routing. 
  _Outside region Other, a row turns auto selection on and off, updates
it now, and shows when it was updated or why its list is missing.
While it loads, a bar takes the switch's place._

* Feat(routing): show App-based routing's apps as logos. 
  _While it's on, a row shows up to ten app logos, the user's own picks
first, and opens the app list. It keeps its height while loading._

* Feat(routing): App-based routing section above the rules. 
  _On Android, App-based routing heads the rules list, since it applies
before every rule. Its switch turns it on and off, and its two modes
sit under its name, the current one in a tinted pill._

* Feat(routing): the general options head the rules list. 
  _Balancer, Resolve destination and IPv6 sit above the rules and can't
be moved. Each value sits at the end of its row and opens its menu
there._

* Feat(routing): the rules list fills the page. 
  _The built-in rules keep the list from being empty, so its empty text
goes and the menu always offers every item._

* Feat(routing): remove the general options panel under the rules. 
  _The panel, its Routing tab and the setting that kept it open are gone.
Its options move to the top of the rules list._

* Feat(routing): the region as a chip in the app bar. 
  _The region leaves the bottom panel for a chip beside the menu, with
its flag and the word Region. Changing it still resets the direct DNS
server, whose default follows the region._

* Feat(routing): a plain button adds a rule. 
  _The expandable button offered a new rule and the predefined rules,
which the built-in rules have replaced._

* Feat(routing): share the list's changes from a bar, after a preview. 
  _While auto selection is on and the list differs from the region's
list, a bar counts the changes. Share opens a sheet, shown like the
app's other sheets, with exactly what gets sent and where before it
opens GitHub. The share item leaves the menu._

* Feat(routing): chips to hide system apps and restore auto picks. 
  _The chip row under the app bar also shows while searching. Restoring
the removed auto picks shows a toast that can undo it._

* Refactor(routing): auto selection leaves the app list page. 
  _Its button and the spinner that took the menu's place while it loaded
are gone. Auto selection lives on the routing page now._

* Feat(routing): the app list follows the mode chosen on the routing page. 
  _The page reads the mode in use and takes its title from it. Its own
mode menu, which still offered "off", is gone._

* Feat(routing): tag auto picks in the app list. 
  _An Auto tag after the name of each auto pick replaces the red dot that
marked the removed ones._

* Feat(routing): search the app list by package name too. 

* Chore(routing): name the exported file after App-based routing. 

* Feat(routing): share the lists the share sheet shows. 
  _Sharing no longer loads the region's list again or asks again: it
opens the issue with the added and removed apps the share sheet
already showed, and the link now encodes its title and body._

* Perf(routing): fetch each app logo once per run. 
  _The plugin lists every installed app for each logo it looks up, so ten
logos took seconds. Each logo now stays until the app closes, which
suits the few logos on the routing page, not whole app lists._

* Feat(routing): auto selection comes on until turned off by hand. 
  _Turning App-based routing on, or changing its mode, runs auto
selection unless the user turned it off with its switch. A region
change or Clear all doesn't count as turning it off by hand._

* Feat(routing): a region change turns auto selection off. 
  _The new region's list isn't applied by itself. As with the auto
selection switch, the auto picks go and the user's own picks stay._

* Feat(routing): turn App-based routing on and off, and change its mode. 
  _Turning it on again brings back its mode and list. Each mode keeps its
own list, and when the mode changes, auto selection moves to it with
that mode's region list._

* Refactor(routing): move auto selection into AppBasedRouting. 
  _Applying, clearing and restoring auto selection move from the app list
into AppBasedRouting, next to the new handlers for its switch and its
Update now button. Results show on a status line instead of toasts,
and a region with no list turns auto selection off. The daily refresh
runs every day instead of after a set interval, and its toast is gone._

* Feat(routing): save App-based routing's switch apart from its mode. 
  _The switch gets its own key, and the mode keeps just Proxy only and
Bypass, with Bypass by default. Turning it off no longer forgets the
mode. A saved "off" from older versions counts as never turned on.
Android reads the new switch, and falls back to the old "off" until
the app has moved it._

* Feat(routing): keep auto selection's loading and result in state. 
  _The loading flag now always clears, even when the download fails, and
stays alive while no page watches it. A new state keeps why the last
auto selection gave no list, for a status line under its switch
instead of a passing toast._

* Feat(region): give the region's name without its code. 
  _presentName turns "Iran (ir)" into "Iran", for texts that put the name
in a sentence, such as "Auto selection based on Iran"._

* Fix(routing): an empty auto selection list means no list. 
  _Some regions have an empty list file, such as direct_cn and proxy_ru.
It was taken as a list with no apps, so auto selection showed as on
while doing nothing. It now counts as no list for the region._

* Fix(routing): tapping an auto-picked app goes auto, removed, yours. 
  _A tap on an auto pick now removes it first, as the user most likely
means, then makes it theirs, then gives it back to auto selection. A
removed app that auto selection no longer picks becomes the user's own
instead of vanishing._

* Feat(rules): pick a rule's package names from the installed apps. 
  _The Package names field of a route rule is back. On Android it opens a
list of installed apps with checkboxes, search and a filter for system
apps; elsewhere it opens the plain text list. Apps the rule already has
come first, and the order stays put while ticking. An app that
App-based routing keeps out of the VPN carries a mark, and once ticked
it says the rule won't apply to it. Apps the rule names but that aren't
installed show as such. The old picker and its notifier, both
commented out, are replaced._

* Feat(rules): built-in rules instead of predefined ones. 
  _Bypass local network, Block ads and harmful sites, and the region rule
are now always in the rule list, tagged Built-in. They can be switched
and moved but not edited or deleted. Their content comes from the app,
so an update can improve it; the saved list keeps only their key,
switch and place. The region rule takes the region's name; it leaves
the list when the region is set to Other and comes back at the top,
turned on, with any other region. A list that lacks a built-in rule,
such as a new or imported one, gets it at the top in its default state.
A new rule now goes first, ahead of every other rule.

The predefined rules sheet goes, and so does the auto selection sheet
that the app list page no longer opens._

* Chore(l10n): carry app-based routing and built-in rule texts into the ten locales. 
  _The same text changes as the English commit. Arabic and Russian carry
more plural forms. The region rule reads "region $region" in Russian,
French and Portuguese, so the country name keeps its plain form._

* Feat(i18n): English texts for app-based routing and built-in rules. 
  _New texts for the App-based routing section and its app list, auto
selection's status, the share sheet, the built-in rules and Undo.
Per-app proxy is now called App-based routing, and Proxy is now Proxy
only. The texts of the old per-app page, the predefined rules sheet and
the General routing options heading are removed._

* Refactor(routing): rename the per-app proxy code after the UI. 
  _Names only, no logic: the per_app_proxy folder becomes app_based_routing;
PerAppProxyService, PerAppProxy, PerAppProxyPage and AppProxyLoading
become AppBasedRouting, AppList, AppListPage and AutoSelectionLoading,
with their files; the perAppProxy route becomes appList; and the code
reads the moved text keys. Imports are re-sorted where a path changed
their order._

* Chore(l10n): move the routing text keys in the ten locales. 
  _The same key moves as the English commit; no text changes._

* Refactor(i18n): move the routing text keys to match the UI. 
  _Only key paths change, no text: generalOptions.region, regions,
balancerStrategy, resolveDestination, ipv6Route and ipv6Modes move up to
routing.*, generalOptions.perAppProxy becomes routing.appBasedRouting,
and dialogs.confirmation.perAppProxy becomes dialogs.confirmation.appList._

* Docs(claude): note hot reload and build_runner watch. 

* Feat(toast): flat toasts with an optional action button. 
  _Update toastification to 3.2. Toasts use the flat style instead of the
filled one, and a toast can carry one action button, such as Undo, at
its end; pressing it closes the toast.

Every toast now stays a fixed time: 4 s, a Material 3 snackbar's time,
or 8 s when it has a button, to read it and reach the button. The
duration arguments are gone, so errors, the clipboard size warning and
the bulk profile update no longer set their own times. A toast with a
button hides the close button, so the button reaches the toast's end._

* Feat(rules): give each new rule a numbered name. 
  _A new rule was always called "Rule", so several new rules looked alike in
the list. Add a random four-digit number, such as "Rule 4821"._

* Fix(rules): accept IPv6 addresses in IP CIDR fields. 
  _The IP CIDR check took only IPv4, and an unescaped dot in its pattern let
any character stand between the last two numbers, so 1.2.3x4 passed.
Parse the address with Dart's own IPv4 and IPv6 parsers instead, and
allow a prefix of up to 32 or 128 bits._

* Fix(makefile): ship the Windows portable package as a real zip. 
  _The portable package is repacked with tar -a, which picks the archive
format from the file extension. The recipe runs in Git's sh, where tar
is GNU tar. GNU tar does not know .zip, so it quietly wrote an
uncompressed tar under a .zip name; v4.0.4 and v4.1.1 both shipped that
way. Windows' own zip support shows the file as empty and Expand-Archive
rejects it, so only tools that read the content, such as 7-Zip, could
open it.

Call Windows' own tar.exe, which is bsdtar and writes a real, compressed
zip for -a. Checked by running the recipe with a stand-in fastforge: the
result opens in Explorer and in Expand-Archive, with the Hiddify folder
intact.

Reported in hiddify/hiddify-app#2348._

* Fix(profile): drop .mobileconfig from the accepted import formats. 
  _A .mobileconfig holds an Apple IKEv2 profile. Hiddify is a sing-box
client and cannot read one, so offering it in the picker only ever led
to a failed import, with a message that reads like a broken file rather
than an unsupported format._

* Fix(router): keep the back button working after a settings sub-page. 
  _The PopScope that sent back to home lived inside the settings branch. Branches
stay mounted after the user leaves them, so it kept answering presses meant for
other branches and the app could no longer be closed with back at all. Reported
upstream as flutter/flutter#193098.

Move the handling to the shell, where exactly one instance exists and it always
belongs to the branch on screen. The NotificationListener beside it keeps the
platform told that Flutter handles back; without it Android stops believing that
once a branch pops a page, and closes the app without calling Flutter.

Verified on an Android 16 emulator with both the back button and the edge swipe._

* Feat(profile): accept more config formats when importing from a file. 
  _The picker allowed .txt and .json only, so a Clash .yaml, a WireGuard
.conf or an .ovpn had to be opened and pasted by hand. It now takes
.yaml, .yml, .conf, .ovpn and .mobileconfig as well.

Widening it exposed two ways the read could fail. utf8.decode is strict,
so one byte that is not valid UTF-8 threw and took the whole import with
it; it now runs with allowMalformed, and a UTF-8 byte order mark is
skipped rather than left in front of the first character, where it
breaks JSON parsing. The path was also dereferenced with a bang, which
the web build never has._

* Fix(profile): name the real host in the deep-link import warning. 
  _The confirmation parsed the deep link itself, whose host is always the
literal "import", so every link claimed to come from the same place. It
now unwraps the link to the subscription URL first and reports that host._

* Fix(connection): log a failed connection at error, not info. 
  _Every status went through one info call, success and failure alike. A
failure carries the core's own panic text, which is the last thing that
should need hunting for among the ordinary comings and goings — and the
app log file now keeps errors only, so at info it was not kept at all._

* Feat(logs): rebuild the logs page. 
  _The page used to show only what the engine said, from a buffer that
started empty every time it opened. It now reads the shared ring, so it
holds every category and already has history the moment it opens.

The list reads like a terminal: oldest at the top, newest at the bottom,
and the view follows the newest line until you scroll away from it. A
long press or a right click copies one line.

Three chips and a search field sit under the list, next to the newest
line rather than the oldest. Two of them hide rows; the third is the
core's log level, which changes what gets recorded, so a toast says it
lands on the next connection. Below 700px the search takes its own row.

Sharing became a choice rather than two buttons: the visible history,
which can be filtered again before it leaves, or one of the files, each
listed only when it exists and has something in it. A history too long
for the clipboard falls back to a file.

Both sheets go through BottomSheetsNotifier, so they get the app's own
width, corners and route rather than a bare showModalBottomSheet._

* Refactor(logs): read the shared ring instead of the engine's stream. 
  _Four pieces did one job. The engine kept its own buffer of the last 300
messages and re-emitted the whole list on every line, a parser turned
those messages into an entity, a repository wrapped the parser, and the
page watched the repository.

The engine already writes each message straight into the shared ring:

    coreLogFor(event.type).log(getLogLevel(event.level), event.message)

so the buffer, the parser, the entity and its failure type are gone. The
repository's last job — making sure the file exists — moved into the
sink that opens it, which leaves nothing for the repository to hold.

The path resolver now points at the engine's real crash file rather than
the goroutine dump it writes at every start. That dump is not a crash
report: it exists on a healthy machine and says nothing about a failure._

* Feat(logs): translate the renamed app log entry. 

* Feat(logs): name the app log file for what it now holds. 
  _The file used to hold everything the app recorded. It now holds errors
from the app and the core alike, so "App log file" named the wrong two
things: the wrong source, and the wrong amount._

* Feat(logging): keep only errors in the app log file. 
  _The file exists so a crash leaves something behind. Everything quieter
than an error is already somewhere better: the page reads the in-memory
ring, and the core keeps its own complete log in data/box.log.

Narrowing it to errors removed three mechanisms that only existed to
make a busy file affordable — the write batching, its timer, and the
size cap with the trim that enforced it. Errors are rare, so each one is
written straight through and is on disk before the crash that follows
it. The file grows by the handful, so it no longer needs bounding.

Four tests cover what the sink now promises._

* Feat(logging): three log categories instead of five. 
  _The page filtered by five prefixes: core, app, ui, infra, boot. Two of
them told the reader nothing — a logger named HomePage already says it
is a widget — so ui is gone and PresLogger writes app like AppLogger.

The remaining three become a type rather than a prefix string, and app
is defined as whatever boot and core do not claim, so loggers from
packages that never heard of our naming still land somewhere.

The ring also returns oldest first now, which is how a log reads on the
page, in the clipboard and in a file, and drops the per-category counts
nothing was reading._

* Feat(logging): drop debug mode, keep only the log level. 
  _Two controls produced one outcome. The app had a debug mode switch it
passed to the core at startup, and the core turns the same flag on by
itself whenever the level is trace or debug:

    static.debug = static.debug || static.logLevel <= LogLevel_DEBUG

So the two could disagree — switch off, level debug, core in debug, app
believing otherwise. The switch is gone and the app reads the level with
the same rule the core uses, which is what isVerbose says.

The buffer size preference lands here too. It answers the same question
as the level does: how much gets recorded._

* Feat(logging): give every level one name. 
  _package:logging spells its levels FINEST, FINE, INFO, WARNING, SEVERE.
The engine says trace, debug, info, warn, error. Both names appeared on
the same page, next to each other, for the same idea.

The engine's win, since those are the ones the user picks from, and the
log file now writes them too. uiLevels is the subset a filter can offer:
FINER and CONFIG are never produced, and SHOUT never needs its own entry
because the filter is a floor and error already covers it._

* Feat(logs): translate the new logs page. 
  _The same 17 strings in the other ten locales, written from the English
rather than from each other, and anchored on the words each language
already uses for core, app and log so the page reads like the rest of
the app.

Drops the two old share buttons and the Settings strings for debug mode
and log level, which no longer exist in the base locale._

* Feat(logs): word the new logs page. 
  _Adds the strings the redesigned page needs: the three filter chips, the
share sheet's sources, the export action and its match count, and the
buffer chip in the app bar.

Drops shareCoreLogs and shareAppLogs, since sharing is no longer two
buttons, and the Settings strings for debug mode and log level, since
neither setting lives there any more._

* Fix(driver): stop the driver extension from blocking the keyboard. 
  _enableFlutterDriverExtension registers a TestTextInput, which takes over
the text input channel. Every debug build called it, so no text field in
the app could accept a real keyboard — the search box on the logs page
would focus and show a caret, and then swallow every keystroke.

It now runs only when asked for, so a normal debug build types again and
the driver is still one flag away._

* Feat(logging): keep the log file across runs, and point at the engine's real one. 
  _Three changes to what lands on disk.

The file is no longer emptied at launch. A crash leaves its evidence in the
previous run's lines, and wiping on startup threw exactly that away. Growth is
bounded instead: past 5 MB the older half is dropped and the newer half kept,
checked every 500 lines rather than on every write. Each run writes a marker
line, since one file now spans several.

Engine lines are filtered to warnings and above. The engine keeps its own
complete log, so repeating its routine chatter here only flooded the file and
ate the cap — while an engine failure still sits next to the app line that led
to it.

coreFile() pointed at <workingDir>/box.log, which nothing writes. The engine
logs into <workingDir>/data/box.log — so "share core logs" has been handing
over an empty file. Adds coreHangFile() for the goroutine dump the engine
writes beside it, which is what a hang needs._

* Fix(logging): point the origin at the caller, and say where logs appear. 
  _Two defects the first real run exposed, neither visible to the analyzer.

The origin pointed at the logger itself. error() captures StackTrace.current
inside the extension, so frame zero was log_level_compat.dart rather than
whoever called it. Frames from core/logger are skipped when picking the origin
now, and the '.<anonymous closure>' suffix is dropped — it said nothing the
file and line did not already say, and splitting it on whitespace produced
'closure>'.

  before  status  <-  LogLevelCompat.error (log_level_compat.dart:29)
  after   status  <-  HiddifyCoreService.startListeningStatus (hiddify_core_service.dart:442)

A terminal showed no logs at all. dev.log writes to the VM service, never to
stdout — verified with a probe: print and debugPrint appear there, dev.log does
not. Printing every record as well would fix the terminal but show everything
twice in an IDE console, so stdout gets one notice at startup naming the three
places records do appear.

CI is unaffected: build failures come from the compiler and the flutter tool,
never through the app's logger._

* Fix(logging): let a phone share its app logs. 
  _A phone in release keeps no app.log — writing one continuously costs storage
nobody reads — so the share menu was hidden there entirely and the user had no
way to send app logs at all.

The history is in memory anyway. Sharing now writes the ring out to
app-logs.txt at the moment the user asks, so the file exists exactly when it is
needed and never otherwise. Continuous cost stays zero, and the menu is useful
on every platform except web.

The export uses its own file name rather than app.log, which the file sink is
still writing to on desktop.

Engine logs were never affected: box.log is written by the engine itself on
every platform._

* Refactor(logging): remove loggy. 
  _The last step of the switch. Sentry becomes a listener like every other sink,
the file sink is attached, and loggy's plumbing is deleted.

  sinks/sentry_sink.dart  replaces analytics_logger.dart. Same rule as before —
                          info and up becomes a breadcrumb, severe and up
                          becomes a reported event — but as a subscription the
                          analytics toggle attaches and cancels, rather than an
                          entry in a printer map. Levels map onto Sentry's five
                          properly now: SHOUT is fatal instead of collapsing
                          into error.

  bootstrap.dart          the three LoggerController calls become logStart,
                          logAddFile and logFinish. This reattaches app.log,
                          which had no writer since the mixins switched.

Deleted: logger_controller.dart, custom_logger.dart, analytics_logger.dart, and
the dependency itself. Nothing imports loggy any more.

Whether to keep the log file is unchanged in effect but clearer to read: worth
its cost on desktop or while debugging, pure waste on a phone in release._

* Feat(logging): split engine logs by their type. 
  _Every LogMessage from the engine already carries a type — CORE, SERVICE or
CONFIG — and hiddify dropped it, so a failed profile import and a thousand
connection lines landed in the same pile.

  core.core     the proxy engine: connections, routing, dns
  core.service  the background tunnel: start, stop, permissions
  core.config   reading and validating a profile

Nothing new is transmitted; the field was already on the wire. When a profile
fails to import you can now ask for core.config alone.

Also renames the boot logger to boot.bootstrap, after the file it reports on._

* Refactor(logging): make the category impossible to get wrong. 
  _Nothing outside custom_loggers.dart builds a Logger any more. A name without a
category would quietly break the logs page filter, so the only way to get one
is through a mixin or a factory, and both stamp the prefix.

Classes use a mixin. Static and top level code cannot — a mixin needs an
instance — so it uses the matching factory. UriUtils, the FFI interface and the
preferences provider were all constructing loggers by hand; they now go through
infraLogger() and appLogger().

Adds CoreLogger, so the engine bridge is a category like the rest rather than a
bare name, and boot., which separates startup from the app layer. Startup logs
are what you read first when the app fails to start, and they were mixed in
with everything else.

Drops LoggerMixin. It declared "this class has a loggy" for ExceptionHandler,
which never used it._

* Refactor(logging): switch the three mixins to package:logging. 
  _The step that moves every app log at once. PresLogger, AppLogger and
InfraLogger now hand out a package:logging Logger.

The getter keeps the name `loggy`, and log_level_compat is re-exported from
this file, so the ~200 classes that write logs are untouched. Only five call
sites needed editing — the ones that passed loggy's own LogLevel as an
argument, which is a type the extension cannot alias away.

Logger names gain a layer prefix: ui., app. and infra. That is what will let
the logs page filter a whole layer, and taking the rest from $runtimeType means
a renamed class cannot leave a stale name behind.

Note app.log receives nothing until the next step. loggy's file printer still
owns the file but no longer has any writers, and the replacement file sink is
not attached yet — two IOSinks on one path would truncate each other._

* Feat(logging): say where an error came from. 
  _Every log line that carries a stack now ends with the method, file and line it
came from, taken from the first frame belonging to this package:

  could not save the profile  <-  ProfileRepository.save (profile_repository.dart:88)

It is appended to the message rather than kept in a separate field, because the
message is the one thing DevTools, the logs page and app.log all display.

error() and fatal() capture StackTrace.current when the caller does not pass
one, so a bare loggy.error('...') still knows its origin. Errors are rare
enough to afford the stack walk.

The stack handed to dev.log is trimmed to this package's frames as well. A raw
trace is about twenty frames, nearly all of them inside Flutter, and the
console printed every one — three lines instead of twenty-two, and the ones
that survive are still clickable in the terminal._

* Fix(logging): stop swallowing the Flutter error report. 
  _FlutterError.onError defaults to presentError, which prints the full formatted
report. Assigning a handler replaced it, so an error that used to arrive as a
complete report with the widget context became a single terse line — which is
why crashes have been hard to read.

  - presentError is called again in debug builds
  - details.library and details.context are now logged; exceptionAsString()
    leaves both out, and they are the parts that say which subsystem failed and
    what it was doing

Also completes log_level_compat with trace() and fatal(), so all six levels the
engine can produce have a short name, not just the four loggy happened to have._

* Refactor(logging): move the crash hooks off loggy. 
  _Both uncaught-error handlers now write through package:logging. The class keeps
the name Logger so the existing Logger.bootstrap.info(...) call sites are
untouched; package:logging's own Logger is aliased to avoid the clash.

Adds log_level_compat.dart, which aliases loggy's debug() and error() onto
fine() and severe(). This is the single reason the migration does not have to
edit the ~200 classes that write logs.

A Dart extension is only visible where it is imported, so it is re-exported
from logger.dart rather than added to every call site._

* Refactor(logging): move engine logs onto the new pipeline. 
  _First real traffic through package:logging. App logs still go through loggy.

The level mapping was rewritten and fixes two defects:

  TRACE had no case at all and fell into the default, so engine trace lines
  arrived as INFO — they looked as important as normal traffic and could not be
  filtered out. FATAL collapsed into error because loggy had nothing above it.
  Six engine levels now map onto six distinct levels, FINEST through SHOUT.

The per-line split is gone. It existed defensively, but the engine already
sends one line per message, so it only allocated a list and multiplied the
per-record work during a connect burst.

Engine records now carry the name `core`, so the logs page can filter the whole
engine in or out with a single prefix check.

Until the file sink is attached, engine lines are absent from app.log. Nothing
is lost: the logs page still reads the gRPC stream directly, and box.log is
written by the engine itself._

* Refactor(logging): run the new pipeline alongside loggy. 
  _Adds the replacement for LoggerController and starts it in bootstrap. Still no
behaviour change: every class logs through loggy, so Logger.root has no writers
and the console and ring sinks receive nothing.

Where loggy took a single printer and needed a class to fan out to the rest,
the root stream accepts any number of listeners, so each destination is just a
subscription that can be attached or cancelled.

Two sinks are deliberately absent until loggy is gone:
  - the file sink, because loggy's FileLogPrinter still owns app.log and two
    IOSinks on one file would corrupt it
  - Sentry, which needs the real SDK integration rather than the bench's
    counting stand-in_

* Refactor(logging): add the ring buffer and file sink, wired to nothing. 
  _First step of moving off loggy. These files are inert: nothing imports them
yet, so behaviour is unchanged.

  ring/log_ring.dart   bounded history the logs page will read. Stores
                       LogRecord objects, not formatted strings, and bumps a
                       revision counter instead of publishing a stream, so one
                       log line does not become one stream event.
  sinks/file_sink*     three files behind one conditional export. The compiler
                       picks the dart:io version natively and a no-op stub on
                       web, which replaces the kIsWeb checks.

package:logging is added next to loggy rather than replacing it, so both
systems can coexist until the last step._

* Fix(debug): import foundation.dart for kDebugMode. 
  _material.dart re-exports foundation.dart with a show list that does not
include kDebugMode, so both entrypoints failed to compile. app.dart
already imports foundation.dart explicitly for the same reason._

* Feat(debug): enable flutter_driver in debug builds. 
  _Both entrypoints register the flutter_driver extension behind kDebugMode,
so a running debug app can be driven from outside — taps, text input,
scrolling, reading widgets, screenshots. kDebugMode is a compile-time
const, so release builds drop the branch entirely.

flutter_driver is declared as a normal dependency, matching how
accessibility_tools is already handled._

* Refactor(i18n): fix the notAvailabeInThisPlatform key spelling. 
  _The key was missing an "l" in "Available". Renamed with `dart run slang edit
move`, which rewrites the key across all eleven locale files in one pass, per
the tooling note in CLAUDE.md.

Key name only — no translated string changes, so this needs no separate en
and locale commits._

* Chore(l10n): carry the routing empty state into the ten locales. 
  _Follow-up to the two previous commits. Every locale had translated the "+
button" and the tap gesture literally, so all ten needed the same rewrite,
translated from the new English text rather than from another locale.

Also adds routeRule.add, the FAB's accessibility label, per locale.

Terminology follows each locale's own routing.title and
predefinedRules.title, so "routing rules" and "predefined rules" read the same
here as on the rest of the screen._

* Fix(a11y): name the routing rules FAB and its menu for screen readers. 
  _The FAB carried only an add icon, so a screen reader announced it as an
unnamed button. It now takes a tooltip, which serves as both the hover label
and the accessibility name: "Add rule" when closed, "Close" when open.

The two menu buttons had their names in a sibling Text widget, so each button
was also announced bare. MergeSemantics joins each pair into one node.

Both menu buttons were built even while the menu was closed and hidden with
Opacity(0), which hides pixels but keeps the widget hit-testable and in the
semantics tree — they were clickable and reachable while invisible. Naming
them would have made that worse, so they are now wrapped in IgnorePointer and
ExcludeSemantics while closed._

* Fix(i18n): drop the tap gesture from the empty routing rules state. 
  _"Tap the + button to create a new rule or choose from predefined rules" was
wrong on the desktop builds, where the button is clicked with a mouse, and it
named the control by its icon shape, which a screen reader user never sees.
It also promised one action while the button opens a menu of two.

Naming the two choices instead removes the gesture entirely, so one string is
correct on every platform, and the wording now matches the two menu labels —
the consistent-verbs rule in .claude/writing/m1-writing.md. Per
.claude/writing/m1-empty-states.md the tagline names the topic and no longer
reads like a button.

Adds routeRule.add for the button's accessibility label, used in the next
commit._

* Chore(l10n): carry the English wording fixes into the ten locales. 
  _Follow-up to the previous commit. Each string was translated from the new
English text, not from another locale, and kept in the v2ray/VPN context.

18 strings per locale, 19 for fa. Four of the English fixes were rules about
English only and changed nothing here: the "don't" to "do not" contraction,
"which" to "that", and the two "config" spellings, which every locale except
fa had already spelled out. fa gets the extra edit for the same reason —
"کانفیگ" to "پیکربندی".

Typography kept per language: fr keeps U+202F inside its guillemets, and the
two Chinese locales keep their fullwidth punctuation._

* Fix(i18n): apply the writing rules to the English strings. 
  _First pass over en.i18n.json against the rules captured in .claude/writing/ —
the three Material Design 3 files, plus the older Material pages for the
subjects M3 does not cover. 22 strings changed:

- "Remember my choice" mixed first person into UI text (m3-word-choice)
- the two version labels dropped their trailing colon (m1-writing)
- seven confirmations lost the polite run-up: "Are you sure you want to
  permanently delete this profile?" is now "Delete this profile? You can't
  undo this." (m1-writing, and m3-ux-writing-best-practices on consequences)
- an em dash and a hyphen-as-dash became periods (m3-grammar-and-punctuation)
- the unverified-link warning takes "do not" over "don't" for weight (ditto)
- "Warning" became "Check this link first", so the title names its topic
  (m3-ux-writing-best-practices)
- "config" spelled out, and "enable" became "turn on" (m3 abbreviations,
  m1 jargon)
- the chain filtering text lost its side-note parentheses and split into two
  sentences (m3-grammar-and-punctuation)
- two strings moved into second person, two ungrammatical ones fixed_

* Fix(ui): move the version label separator out of the translation. 
  _The M1 writing rules in .claude/writing/m1-writing.md say a label takes no
colon. The two version labels in the update dialog carried a trailing ": ",
and the dialog glued them straight onto the version number, so dropping the
colon would also drop the space and render "Current version1.2.3".

Put the space in the widget instead. The labels lose the colon in the next
commit, and a translator can no longer break the spacing in ten locales by
trimming a trailing space._

* Fix(readme): render the Google Play badge in local previews. 
  _The badge pointed at a github.com /blob/ URL. GitHub redirects those to the
raw bytes for images, so it rendered there, but every other renderer gets an
HTML page back and draws a broken image.

A relative path works in both places, and drops the stale hiddify-next repo
name at the same time._

* Docs(i18n): move the writing rules out of docs/ into .claude/ 
  _docs/ is not a documentation tree here - it holds one image, the Play Store
badge, which six README files link to through a GitHub URL. The nine writing
files are read by Claude, not published, so they belong beside the other
Claude project files._

* Docs(i18n): replace copied writing rules with captured sources and links. 
  _CLAUDE.md carried a 48-line summary of the Material writing rules with no
clear provenance, plus slang command documentation copied from pub.dev.
Both are now sourced.

The nine writing docs under docs/writing/ each carry their source URL and
capture date, so they can be refreshed later:
- three from the M3 style guide (all it has)
- six from the older Material site, for subjects M3 does not cover

slang is not captured at all. Its README is one page, so CLAUDE.md keeps a
link map into it instead, one line each on which section answers what.

Dropped along the way: the standard button labels, which the confirmation
page turns out never to define; the per-language exception list; and the
rule about preserving placeholders and keys.

The remaining prose is only project decisions - context, English first,
long strings wait for approval, en commits alone._

* Chore(l10n): apply the Material Design 3 rules to the ten locales. 
  _Carries 3662764c into every locale, following the rules now recorded in
CLAUDE.md rather than copying English shape.

Colons dropped from all 19 proxyInfo labels in each locale, 190 in
total, including the full-width colons the Chinese files used.

Quotation marks follow each language instead of the ASCII quotes most
files carried: guillemets for Arabic, Persian and Russian; French adds
its narrow no-break spaces; curly quotes for Spanish, Indonesian,
Portuguese, Turkish and Simplified Chinese; corner brackets for
Traditional Chinese. Simplified Chinese also loses the spaces it had
around them, which do not belong with full-width marks.

The ellipsis character replaces three dots in the five in-progress
strings per locale.

Turn on / turn off replaces enable / disable where the language draws
that distinction: Spanish moves from habilitar to activar, Turkish to
aç / kapat, both Chinese to 开启 / 关闭. Arabic, Persian, French,
Indonesian, Portuguese and Russian already used their turn-on verb.
The IPv6 dropdown becomes a state rather than an action in every
locale: Off / On, Desactivado / Activado, Kapalı / Açık, 关闭 / 开启.

The link warning loses its "we" in all ten, matching the English fix.

please / por favor / veuillez / harap / пожалуйста / lütfen / 请 removed
from the Psiphon licence text.

Final periods added where a string has two or more sentences:
contentTooLarge, unblocker.msg, and useXrayCoreWhenPossibleMsg, which
was missing one in six locales — using 。 for the two Chinese files.

Verified: zero violations across all eleven locales for colons after
labels, three-dot ellipsis, straight quotes, missing final periods and
exclamation points. dart run slang analyze --full stays clean._

* Chore(i18n): drop "we" from the unverified-link warning. 
  _Material says to avoid "we" unless a real person is acting for the
user. "We can't verify this link" made the app speak as a company in
the one dialog where the user needs a fact, not a voice._

* Chore(i18n): bring English fully in line with Material Design 3. 
  _Applies the rule set just written into CLAUDE.md, including the two
rules the old summary had wrong.

Colons dropped from all 19 proxyInfo labels. Material says to skip
colons after labels, and the layout makes it worse than style: the row
is spaceBetween, so the label sits far left and the value far right,
leaving the colon stranded in empty space. This reverses the isGroup
change from e6192f5c, which added a colon to match its siblings when
all 19 were wrong. newVersion.currentVersion keeps its colon because
that TextSpan is followed immediately by the version number.

Periods added to the two multi-sentence strings that lacked them,
contentTooLarge and chain.levels.unblocker.msg. Both already used a
period between their sentences, so they contradicted themselves.

Curly quotes and apostrophes replace the straight ones, 16 quote pairs
and 9 apostrophes. As a side effect the escaped \" sequences are gone
from the JSON.

The ellipsis character replaces three dots in the five in-progress
strings. The truncated-path example keeps literal dots.

Enable/Disable become Turn on/Turn off across labels and prose. The
IPv6 route dropdown reads Off/On instead, since those are option values
rather than actions.

"Please read them carefully before proceeding" loses the "please" and
the stiffer verb. The WARP consent switches to active voice.

The auto-selection dialog dropped the passive "was disabled due to the
region change" for "was turned off because the region changed"._

* Docs(i18n): write the full Material Design 3 rules into CLAUDE.md. 
  _The principles list compressed MD3 to "sentence case, concise, no
trailing period on short UI strings, action-oriented". That was enough
to miss real rules, and I did miss two of them: colons are meant to be
skipped after labels, and periods ARE required once a string holds more
than one sentence. The old wording implied the opposite of both.

Replaces it with the actual rule set from Material's writing style
guide, the M3 grammar and punctuation page, and Material's error
patterns page, grouped by capitalization, punctuation, voice and tone,
word choice, errors, and buttons.

Also records how far the rules travel into the other ten locales, since
several are English-only or script-specific: letter case does not apply
to Arabic, Persian or CJK; contractions and singular "they" are English
only; each language keeps its own quotation marks and spacing; and
plurals follow that language's real CLDR forms._

* Chore(l10n): sync the ten locales with the reworked English. 
  _Follows f73458d7 and 5f2b8e61, which changed 40 English strings. Around
half of those changed meaning rather than wording, so the existing
translations were wrong, not merely stale:

- the clipboard entries said "add" in every locale, but the action is a
  copy: نسخ, Copiar, کپی, Salin, Копировать, kopyala, 复制, 複製
- isGroup was a sentence ("Is group") and is now a label, so its ten
  translations gain the colon their siblings already had
- both license messages became two short sentences naming the fix
- badResponse names the server, invalidConfig went singular
- experimentalNotice points at Settings by the name each UI uses
- eight toasts dropped "successfully" in all ten languages

Fills every gap the analyze report has been carrying:

- remainingDuration and bulkSuccess return as real plurals, in each
  language's own CLDR forms. Arabic gets six (zero/one/two/few/many/
  other), Russian four with the noun case changing per form, Indonesian
  Turkish and both Chinese a single "other" because those languages do
  not inflect a noun after a number. This is the bug that started the
  thread: the old hardcoded string could not have been right anywhere.
- remainingUnlimited, openWebPage, support, openLinkTitle,
  openLinkAction and the five unknownDomainsWarning strings
- French was missing addProfileByDeepLinkWarning and
  importRouteRuleByDeepLinkWarning outright, so French users saw
  English on both, one of them a security prompt

Removes youAreAboutToVisit and thisWebsiteIsNotInOurTrustedList, the
two keys that no longer exist in English. They were the only entries in
the unused report, which is now empty for all ten locales.

Sentence case in the routing hints reaches id, pt-BR and tr, the three
locales that had copied English's old Title Case; es, fr and ru never
had it.

avoidIfUnsure keeps the wording that was already there, per review.

dart run slang analyze --full now reports nothing missing and nothing
unused across all eleven locales._

* Chore(i18n): keep "connection profile" in the empty-profile message. 
  _The previous shortening dropped "connection" from "connection profile".
That is the term the rest of the UI uses, and someone seeing this
message has no profiles yet, so "profile" alone gives them nothing to
attach the idea to.

Restores the full term, brings back a friendly opening, and links the
two paragraphs: the first now asks for VPN *server* details, which is
what the second offers to help create._

* Chore(i18n): tighten English against UI-writing and warning guidance. 
  _Second pass over the base locale, after reading Material Design 3, the
Microsoft UI text style guide, and Mozilla's research on security
warnings. 39 strings.

Warnings now name the concrete risk instead of the abstract one, which
is the change Mozilla measured a 22-50% drop in warning-dismissal from:

- importRouteRuleByDeepLinkWarning said importing from untrusted
  sources "can be a security risk"; it now says route rules decide
  where your traffic goes. Its title also loses a stray hyphen.
- ownResponsibility read as a liability disclaimer that blamed the
  user ("Any loss from misuse is your own responsibility") and is now
  "You continue at your own risk".
- avoidIfUnsure is deliberately left alone.

Errors state the fix rather than the mechanism. The WARP and Psiphon
license messages were one passive sentence naming the feature twice;
both are now "This profile uses X. Accept the X license to continue."
"Bad response" and "Bad certificate" say which thing is invalid.

Filler removed: eight toasts dropped "successfully", which adds no
information and inflates every translation of them.

Verbs match the action: clipboard entries said "Add"/"URL to
clipboard" where the action is a copy, and the QR entries omitted
"code". Note this makes the existing ten translations of these keys
wrong rather than merely stale.

Sentence case finishes the job started in dfea6ace: the routing hints
still capitalised "Process Name", "Process Path", "Port Range" and
"Domain Suffix", and several locales had copied that.

proxyInfo labels read like field dumps ("Is selected:", "Is group");
they are now plain labels, and isGroup gains the colon its siblings
all had.

One screen, one name: "config options page" now points at Settings,
and "Quick setting options" and "Route general options" are named the
way the UI names them.

noActiveProfile drops from 44 words to 25, loses the marketing aside
and the curly apostrophe, and stops using "connection" three times in
one sentence._

* Fix(l10n): apply the translation principles to all ten locales. 
  _Reviewed every non-English locale line by line against the project
translation principles. Also drops remainingDuration and bulkSuccess,
which became slang plural maps in the base locale, so the flat strings
the ten locales still carried no longer matched that structure; both
fall back to English until the next translation pass.

Wrong syntax in a user-facing hint (ar, pt-BR, ru, zh-CN, zh-TW):
validPortRangeEx taught "1-65000", but the app parses a colon. Five
locales share the defect, so it came from an older English string
rather than five independent mistakes.

Text that was never translated (tr, zh-TW):
- tr memoryLimit was the English "Memory limit", sitting directly above
  its own Turkish description
- tr tap_license read "Licence"
- zh-TW enableAnalyticsMsg had an English "and" mid-sentence

Wrong script in the Traditional Chinese file:
- simplified 护/过/规则 replaced with 護/過/規則
- addProfileByDeepLinkWarning had been copied from zh-CN wholesale:
  simplified vocabulary (添加/配置 instead of 新增/設定檔) and ASCII
  quotes instead of 「」
- directPort said 本地 (zh-CN) where Taiwan uses 本機, as the next line
  already did

Terms the files spelled two different ways:
- id: proxy/proksi and Fragment/fragmen/Fragmentasi, now one form each
- fa: Psiphon, Fragment, TUN and IP each had a transliterated variant
- ar: WARP was spelled وارب, fragment as التجزئة, Telegram as التيليجرام
- ru: one stray "Warp" among six correct "WARP"
- padding is kept in English in the six Latin-script locales, matching
  how they already treat Fragment and Balancer; the CJK locales keep
  填充 because they localize systematically

Sentence case per Material Design 3, respecting each language:
- Title Case removed from id, pt-BR, tr, es and the license dialogs
- es and pt-BR continue lowercase after a colon; tr keeps its capital,
  because TDK capitalizes a full sentence after one
- fr regions.cz is now "République tchèque"; pt-BR keeps "República
  Tcheca", which is the correct official form there

Mistranslations:
- id mixedSniCase used "kasus" (a legal case) for letter case
- fa delay.timeout said the test failed rather than timed out

Trailing periods dropped from activeProfileName in the seven locales
that had them, clearListMsg switched from past to future tense in all
ten, and lanSharing regained the "secure" that English gained in
39539c63. es fixes two strings that slipped into formal usted where the
file otherwise uses tú, one of them a security warning._

* Refactor(profile): use the plural remaining-days string. 
  _remainingDuration is now a slang plural taking a num, so the ">365 days"
branch can no longer pass the infinity glyph through it. Read the
dedicated remainingUnlimited string instead._

* Chore(i18n): align English strings with Material Design 3. 
  _Apply the project translation principles to the base locale:

- sentence case: "QR code", "Fragmentation packets", "Psiphon license
  agreement", "Extra security & unblocker", and the Psiphon license
  links, which now match the WARP dialog wording
- drop trailing periods from the two short strings that had them
- restore standard casing for technical terms: WARP, TUN
- reword six strings to be concise and action-oriented, e.g.
  "Reconnecting to apply changes..." and "Cannot be empty"
- turn the two hardcoded plurals into slang plurals so a count of 1 no
  longer renders "1 days"; the infinite case moves to the new
  components.subscriptionInfo.remainingUnlimited key_

* Chore(analysis): clear the last analyzer infos. 
  _Redundant async removed from three functions that never await, and
EdgeInsets.all(0) replaced with EdgeInsets.zero.

The two empty catches in closeFront now log at debug level. Only one of
the two close modes matches how the channel was opened, so the other is
expected to throw; swallowing it silently also hid any real failure.

Three cases are silenced rather than changed. jsonObject stays dynamic in
profile details because that parsing belongs to another package and is due
for removal. The bare bgClient statement in isInitialized is a deliberate
read of a late field, now written as a discarded local. And throttle only
reads the timing of its window stream, never the value, so the bool inside
it is meant to be dropped.

Analyzer is clean: 243 diagnostics at the start of this branch, 0 now.
All 119 tests pass._

* Build: declare flutter_test as a dev dependency. 
  _It was commented out, so all six test files imported a package the project
did not declare and the analyzer flagged each one. flutter_test was already
resolving transitively: enabling it changes exactly one word in the
lockfile, transitive to direct dev, with no version moving. All 119 tests
pass and the release build is unaffected, since dev dependencies are never
compiled into the app and flutter_test ships with the SDK._

* Chore(analysis): drop the last two deprecated Riverpod APIs. 
  _ProviderScope(parent:) nested a second container under the one bootstrap
builds, so where a provider ended up depended on whether bootstrap or the
UI touched it first, and a parent-side provider could never reach an
instance created in the child. UncontrolledProviderScope reuses the single
container, so the observers move onto ProviderContainer itself.

_showIp existed only to give IPText a bool and buzz on reveal, and
Ref.listenSelf is going away in 3.0. The state is local to one widget, so
it is now a useState hook and the haptic fires from the tap handler. Two
consequences: each IPText keeps its own state (only one is ever on screen
today), and the 20 second disposeDelay grace period is gone._

* Refactor(dialog): move radio selection onto RadioGroup. 
  _Flutter 3.32 deprecated groupValue and onChanged on Radio and its list
tiles; the group state now belongs to a RadioGroup ancestor. The three
selection dialogs each wrap their Column in a typed RadioGroup and the
tiles keep only their value._

* Chore(analysis): use plain Ref instead of the deprecated per-provider refs. 
  _riverpod_generator still emits AppUpdateRepositoryRef, EnvironmentRef,
LogRepositoryRef, LogPathResolverRef and StatsRepositoryRef, but all five
are deprecated and go away in Riverpod 3.0. The provider functions now take
Ref directly, and RefLifeCycle extends Ref instead of AutoDisposeRef.

Verified against riverpod 2.6.1: keepAlive(), onCancel, onDispose and
onResume all live on Ref, so disposeDelay keeps working unchanged.
AutoDisposeRef only added the deprecated maintainState, which is unused.

Ref itself is not exported by riverpod_annotation, so the four provider
files now import hooks_riverpod. Generated code was rebuilt to match._

* Chore(analysis): replace deprecated withOpacity with withValues. 
  _Color.withOpacity loses precision and is deprecated in favour of
withValues(alpha:). Seven call sites converted across the skeleton
placeholder, both work-in-progress connection buttons, and the active
proxy card.

The active proxy card also dropped a withOpacity(1) outright: alpha 1
is what the surface colour already was, so the call did nothing._

* Chore(analysis): clear the remaining analyzer warnings. 
  _Removed what was provably dead: three duplicate arms in the connection
button image switch (unreachable since the switch was written in 1bdae7a0),
the orphaned _debugUpgrader constant, an unused _logger and its import, the
_keyMap left over from an unfinished gRPC factory, and an unread local in
HiddifyCoreService.stop().

Two intentional cases were kept and silenced instead: the `&& false` guard
in LoggerController (added upstream in b5f6a06f for iOS stability) and the
defensive default arm in getCoreLogLevel.

_sanitize now writes to a local instead of its own parameter.

Behavior is unchanged throughout; the analyzer reports zero warnings._

* Chore: apply dart fix across lib and test. 
  _Automated cleanup only: unused imports dropped, redundant `break` removed
from Dart 3 switch cases, `Key? key` folded into `super.key`, `final`
promoted to `const`, braces added to single-line flow control, imports
sorted, and the deprecated ColorScheme.background swapped for .surface
(same value, new name).

One fix was deliberately reverted: dart fix removed
`withTrustedRoots: false` from the mTLS SecurityContext because false is
already the default. The core connection must trust only its pinned
certificate, so that intent stays spelled out with a local ignore._

* Chore(analysis): exclude generated and vendored code from the analyzer. 
  _The protobuf/gRPC output under lib/hiddifycore/generated/ is produced by
protoc and json_editor.dart is a vendored copy of json_editor_flutter.
Neither is ever hand-edited, yet together they accounted for 148 of the
243 analyzer diagnostics, burying the findings in our own code.

Compilation still covers both; only the analyzer stops reporting them._

* Feat(settings): give VPN sharing a permanent generated password. 
  _The user had to invent and maintain the LAN sharing password, and an
empty one silently shared the VPN with no authentication at all.

Generate a 16-character password with Random.secure the first time
sharing is turned on, store it, and reuse it from then on. Sharing that
was already enabled without a password gets one as soon as the tile is
shown. Visually ambiguous characters are left out of the alphabet so the
password survives being typed by hand from the QR code.

With the password out of the user's hands, the edit dialog, the subtitle
and the no-password link branch are gone, and the tile is a plain
SwitchListTile again._

* Chore(l10n): drop the removed VPN sharing password keys. 
  _Mirror the English change in the other ten locales: lanSharingPassword
and lanSharingPasswordNotSet no longer exist._

* Feat(settings): rename VPN sharing to Secure VPN sharing. 
  _The tile no longer shows or edits a password, so the title itself has to
tell the user the shared link is protected.

Drop the two keys the old password UI needed:
- lanSharingPassword (input dialog title)
- lanSharingPasswordNotSet (subtitle placeholder)_

* Feat(profile): merge enable-warp and enable-psiphon into extra-security. 
  _Warp and psiphon are mutually exclusive — the core runs one chain mode at a
time — so the two boolean headers become a single `extra-security` header
holding the mode. UserOverride follows, replacing `enableWarp`/`enablePsiphon`
with `extraSecurity`, bumped to v2 with a read-time migration; psiphon wins
when both were set, matching v1 where it overrode warp.

The value is matched strictly against ChainMode: it must equal a documented
mode key exactly or it is ignored, so no case folding and no lists. `profile`
is never accepted from a subscription, since chaining to another profile is the
user's choice. ChainMode and ChainStatus also replace the hardcoded strings.

The raw header is consumed rather than passed through — `extra-security` is on
the output allow-list, so an unrecognised value would otherwise reach the built
config as a string where the core expects an object._

* Feat(profile): let a subscription tune fragmentation via a fragment header. 
  _Replaces the `enable-fragment` boolean with `fragment`, which carries the same
value as a proxy link's own `fragment` parameter, so a provider can set the
size and sleep instead of only switching fragmentation on.

The value is read exactly like a proxy link: a full `size,sleep,method`
triplet, or `tlshello,size,sleep`. Anything shorter, or a size or sleep that
isn't a valid range, is incomplete and leaves fragmentation off rather than
enabling it with half the values.

The user's own setting still wins, and enables fragmentation with the size and
sleep from their settings — it carries no values of its own._

* Fix(profile): resolve profile names from every documented source. 
  _Two gaps in the name hierarchy:

content-disposition was matched with `filename="..."` only, so the RFC 5987
extended form `filename*=UTF-8''<percent-encoded>` — how servers send a
non-ASCII name — was skipped and the provider's real name was lost. The
extended form is now preferred and decoded, falling back to the quoted form.

The steps also mixed `isEmpty` with `isBlank`: a whitespace-only result was
treated as a name by the later steps but as blank by the final fallback, so a
real url fragment or filename could be dropped in favour of "Remote Profile".
Every step now treats whitespace as blank.

Also documents that the url-based steps are remote-only._

* Fix(profile): ignore an invalid profile-update-interval. 
  _The interval was read with int.parse, so a decimal or any non-numeric value
threw and — like the subscription-userinfo case — failed the entire profile
parse rather than just the auto-update setting.

The convention is a positive integer number of hours, so anything else
(garbage, a decimal, zero or negative) is now ignored and the profile keeps
its default update behaviour._

* Fix(profile): tolerate a malformed subscription-userinfo header. 
  _The header was split on `;` and every segment was assumed to be a
`key=value` pair, reading index 1 unconditionally. A trailing `;`, a stray
`;;` or any malformed token therefore threw — and because parse() is wrapped
in a single try/catch, the whole profile failed to load: no name, no traffic,
nothing. A trailing semicolon is common in the wild.

Segments without a `key=value` pair are now skipped instead._

* Feat(profile): show provider links as a cycling chip. 
  _Renders the provider's web page and support links as a single chip below the
main profile card. With both present the chip cycles every 10s: it slides up
behind the card, then the next one slides down into place. The card's bottom
corners square off so the chip reads as attached to it.

A tapped link is checked against the trusted list first: a trusted link opens
after a plain confirmation, anything else goes through the countdown warning.

Hidden behind ProfileTileConst.showProviderLinks while the design is decided._

* Feat(dialog): hold back the open button on unverified links. 
  _Reworks the unverified-link dialog so it informs rather than alarms: an
unverified link is not necessarily malicious, so it drops the icon and the
error styling and states plainly that the link cannot be verified.

The Open button stays disabled for 10 seconds with a visible countdown, the
same friction used for sensitive permissions, so the note is actually read._

* Feat(core): add a curated trusted-link list. 
  _Scammers publish look-alike channels and sites (e.g. t.me/Hiddiify vs the
real t.me/hiddify) inside fake subscriptions to collect donations meant for
real providers. This adds the list used to tell a verified provider link from
an unverified one.

Matching is exact on the whole url, after normalising the scheme, a leading
`www.`, host case, a trailing slash and any fragment — so a look-alike handle
never matches. The list is managed by the project manager and holds Hiddify
only for now; there is no public request flow to be added to it._

* Refactor(profile): move provider urls out of SubscriptionInfo. 
  _`profile-web-page-url` and `support-url` were stored on SubscriptionInfo,
so they were only kept when the `subscription-userinfo` header was also
present. They are independent headers, so they move onto RemoteProfileEntity
and are now parsed unconditionally._

* Feat(i18n): add provider link and unverified-link warning strings. 
  _Strings for the profile web page / support chips and for the warning shown
when a subscription-provided link is not in the trusted list._

* Refactor(profile): overlay the sort and update buttons on the list. 
  _Switches the profiles modal from a Column to a Stack so the buttons float
above the list instead of taking their own row. Bottom list padding is
increased to keep the last profile reachable._

* Feat(settings): allow hiding the LAN sharing leading icon. 
  _Adds a `showLeading` flag to LanSharingPreferenceWidget and turns it off
in the quick settings modal, where the leading icon is redundant._

* Fix(deep-link): read profile name from the url fragment. 
  _The `?url=` deep-link form documented as
`hiddify://install-config?url=<uri>#<name>` never picked up the name:
the parser only read a `name=` query parameter and ignored the fragment.
Prefer an explicit `name=` and fall back to the fragment.

Adds tests covering both deep-link forms and the other panel schemes._

* Chore: replace aider translation setup with Claude instructions. 
  _Remove the aider-based translation helper and migrate its workflow into
Claude Code project instructions.

- delete .aider.conf.yml and SLANG.md
- remove aider history/cache entries from .gitignore
- add CLAUDE.md documenting the slang translation workflow
- git-ignore slang analyze reports (_missing/_unused_translations*.json)_

* Chore(i18n): localize pin/unpin. 
  _Translate common.pin / common.unpin into all non-English locales._

* Feat(profile): pin profiles above the sorted list. 
  _Add a pinned column (DB schema v7 + migration; drift steps/schema/test helpers regenerated) plus a README documenting the migration workflow. The profiles list now orders active -> pinned -> sorted; Pin/Unpin is the first profile-menu item and pinned list tiles show a pin badge. Pin state persists and a subscription refresh no longer clobbers it (toUpdateEntry omits pinned)._

* Feat(profile): add pin/unpin labels (en) 
  _English base-locale strings for the profile pin/unpin action. Kept as its own commit (source locale); other languages follow separately._

* Chore(i18n): drop translation keys orphaned by profile changes. 
  _Remove pages.profiles.msg.update.successNamed (single updates no longer toast on success) and components.subscriptionInfo.{remainingTime, remainingDurationNew, remainingUsage, profileSite, profileSupport} (only used by the deleted New*SubscriptionInfo widgets) from en and all locales._

* Chore(i18n): localize new profile update and sort strings. 
  _Add translations for bulkSuccess, bulkPartial and the sort direction labels (newestFirst/oldestFirst) across all locales, matching the keys added to en._

* Feat(profile): clearer sort dialog and persisted sort choice. 
  _Fix swapped sort labels, replace the ambiguous up/down arrow with explicit direction labels (A -> Z / Z -> A, Newest/Oldest first) shown as a subtitle, and default to the natural direction per sort type. Persist the sort choice via a new general preference so it survives app restarts._

* Fix(profile): keep tile state stable when the list re-sorts. 
  _Key profile tiles by id so their update indicator and animation aren't lost when the list reorders (it sorts by last-update, so an updated profile jumps position)._

* Feat(profile): summarize bulk subscription updates in one toast. 
  _Route bulk updates through UpdateProfileNotifier.updateProfile so each tile shows its status, and report one aggregate toast (N success, M failed with names) instead of one per profile. Single user-initiated updates no longer toast on success. Toast titles now wrap to multiple lines and error toasts stay longer to fit the failed names._

* Feat(profile): show subscription update status on profile tiles. 
  _Replace the leading action icon with a live status: a spinning indicator while updating, then a transient success/failure icon (cross-faded). The result is held for 2s inside UpdateProfileNotifier so it survives list rebuilds/reordering. Also tidy ProfileTile (extract body/title/tap helpers, drop commented-out code and the unused color param) and remove the never-used ProfileTileMain widget._

* Feat: fire connection haptic on verified ping, not on Connected state. 
  _Move the success heavy-impact from the Connected() transition to the
moment the tunnel has a valid url-test ping, so it fires when the
connection actually works. Add a medium then heavy buzz when a live
connection times out, and a heavy buzz when it recovers.

Extract the delay-validity threshold into ConnectionConst.maxDelay /
isValidDelay as the single source of truth, and route the connection
button, system tray, proxy tile, and delay indicator through it._

* Feat: use CupertinoPage on iOS for native swipe-back gesture. 
  _Return a CupertinoPage from customTransition() on iOS so pushed pages get
the native interactive edge-swipe (pop) gesture, which CustomTransitionPage
does not support. Other platforms keep the existing slide/fade transitions._

* Chore: bump hiddify-core to db74dfc. 
  _Update the hiddify-core submodule to db74dfc (main HEAD), which moves
hiddify-sing-box onto the testing-merge-base line (AWG/amnezia option
API, public RedirectStderr, removed broken client submodules)._

* Feat: update ChainMode to include selectable modes and add fromStored method; implement tests for new functionality. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-app. 

* Add new configuration profiles for region 'ir' 
  _Added new configuration profiles with consent details and security information._

* Compress libs. 

* Feat: enhance ProfileParser to handle additional link schemes and improve test coverage. 

* Restore build matrix for Android, Windows, Linux, and macOS platforms. 

* Refactor: remove unused WifiManager and update readWIFIState implementation. 

* Fix. 

* Test. 

* Test. 

* Chore: update GitHub Actions workflows and submodule reference. 

* Merge pull request #2357 from kokhlo/fix/region-picker-locale-coverage. 
  _test: cover region picker labels across locales_

* Test: cover region picker labels across locales. 

* Merge pull request #2361 from kokhlo/fix/restore-connection-on-startup. 
  _fix(desktop): restore the tunnel on startup when the user left it running_

* Fix(desktop): restore the tunnel on startup when the user left it running. 

* Merge pull request #2359 from kokhlo/fix/portable-zip-format. 
  _fix(windows): package the portable build as a real zip instead of a tar_

* Fix(windows): package portable build as a real zip archive. 

* Feat: add cancelNotification method and update notification handling. 

* Limit memory usage of IDE. 

* Merge pull request #2235 from veto9292/merge-routing-with-route-rule. 
  _feat: post-routing hardening — deep-link safety, Psiphon licenses, profile import, and Linux fixes_

* Feat: add importRouteRuleByDeepLinkWarning translations. 

* Feat: add importRouteRuleByDeepLinkWarning translations for other languages. 

* Feat(routing): enhance deep link handling and add routeRule parameter to RoutingOptionsPage. 

* Feat(routing): enhance clipboard import/export with deep link support. 

* Feat(routing): add routeRule parameter to RoutingOptionsPage and import rules from deep link. 

* Translations: add dialogs.confirmation.importRouteRuleByDeepLinkWarning. 

* Feat(settings): move VPN sharing password to config options and exclude from export. 

* Feat: update Spanish pages.settings.inbound translations to match en. 

* Feat(settings): implement LAN sharing functionality with password support and UI integration (adding to quick settings section) 

* Feat(settings): add new port configuration options and integrate with inbound options page. 

* Feat(settings): add trailing widget support to ValuePreferenceWidget and implement SwitchPreferenceWidget. 

* Pubspec.yaml: remove unused packages. 

* Feat(linux): enhance desktop entry with localization and AppImage update keys. 
  _- Add Keywords and Comment fields with Persian (fa) translations.
- Add X-AppImage-* metadata keys to enable auto-update via tools like AppManager.
- Extract AppImage version dynamically from version.json._

* Fix AppImage launch crashes with launcher %u args and enable deep-linking. 

* Aider: Translation helper. 

* Build: update macOS plugin registrant after dependency removal. 

* Chore(makefile): optimize Linux docker builds and fix core download URL. 
  _- Improve docker build context by excluding build/source directories instead of running 'flutter clean', accelerating local Linux development performance.
- Update release URL for hiddify-core._

* Fix(router): pass triggeredByDeepLink flag when auto-importing profiles. 

* Refactor: resolve LAN IP via core RPC in settings. 

* Build: update dependencies and remove unused packages. 
  _- Remove 'network_info_plus' since LAN IP is now fetched natively via core gRPC RPC.
- Remove 'bottom_navy_bar' as it is no longer used in the project.
- Upgrade 'protobuf' dependency to ^5.0.0._

* Chore: sync proto files from hiddify-core. 

* Chore: regenerate protobuf bindings. 

* Feat: add common.file translation to multiple languages. 

* Feat: add file import option for profiles and adjust modal grid layout. 

* Feat: add Psiphon license translations and update WARP messages. 

* Feat: add Psiphon translations and fix warp message trailing periods. 

* Feat: add Psiphon override support and unified chain license flow. 

* Feat: add addProfileByDeepLinkWarning translation for ar, tr, zh-TW. 

* Refactor: rename addProfileFromLink key and add translations. 

* Looking at the diff and the error message, I need to create a proper SEARCH/REPLACE block that exactly matches the existing content. The issue is that the SEARCH block needs to match the exact whitespace and structure in the file. Based on the error output showing the actual file content, here's the corrected version: 
  _assets/translations/en.i18n.json
```json
<<<<<<< SEARCH
      "routeRule": {
        "delete": {
          "title": "Delete rule",
          "msg": "Are you sure you want to delete the \"$rulename\" rule?"
        }
      }
    },
=======
      "routeRule": {
        "delete": {
          "title": "Delete rule",
          "msg": "Are you sure you want to delete the \"$rulename\" rule?"
        }
      },
      "addProfileFromLink": {
        "title": "Add Profile?",
        "message": "An external link from \"${host}\" is requesting to add a new profile. Do you want to import it?"
      }
    },
>>>>>>> REPLACE
```_

* Refactor: use slang translations for add profile dialog. 

* Merge pull request #2240 from jabagawee/fix/core-init-toast-crash. 
  _Prevent blank-screen launch when core init fails during bootstrap_

* Make hiddify-core init non-fatal during bootstrap. 
  _hiddify-core initialized through _init, which rethrows on failure.
When core setup fails (for example when its port is already in
use), the failure handler reports the error and the app is meant to
keep running, but a rethrow here aborts lazyBootstrap before
runApp() and leaves a blank screen.

This commit switches it to _safeInit so a setup failure is logged
and the app still launches, matching how the active profile and
system tray are already initialized. This is defense in depth
alongside the notification overlay guard._

* Guard notifications against a missing toast overlay. 
  _Errors surfaced during bootstrap call showErrorToast before
runApp(), when no Toastification overlay exists yet.
findToastificationOverlayState then null-checks a null value and
throws, and that exception propagates out of bootstrap before
runApp() is reached, leaving the app on a blank screen.

This commit wraps the show call in a try/catch that logs and
returns null when the overlay is not available, so a notification
can never abort startup or crash the app. _show now returns a
nullable item, matching the already-nullable public show methods._

* Merge pull request #2241 from fcdm25/fix-1974-unlimited-traffic-sentinel. 
  _fix(profile): show subscription-userinfo total=0 as unlimited (#1974)_

* Fix(profile): treat subscription-userinfo total=0 as unlimited (#1974) 
  _The parser maps total=0 to an ~857 GiB sentinel, but the UI only treats >10TB as
unlimited (isInfinitSize / profile_tile.dart), so it rendered as a finite cap.
Raise the sentinel above the 10 TB gate._

* Update. 

* Merge pull request #2189 from veto9292/merge-routing-with-route-rule. 
  _Merge routing with route rule_

* Replace IconButton with ExpandButton for Quick Settings and improve quickSettings translations. 

* Update sing box repo and model for adding route rule and removing blockAds and bypassLan. 

* Move chain section and rename routeOptions to routingOptions. 

* Merge route_options_page and rules_page into routing_options_page, add expandable route general options, FAB menu, and empty state for rules list and more... 

* Using go router instead of Navigator. 

* Remove package section from rule (replaced by per-app proxy), remove PopScope logic (moved to onExit in routing config notifier), and update navigation and route logic. 

* Get validator from RuleEnum instead of constructor parameter to simplify and bypass go_router limitations. 

* Replace hardcoded strings with translations. 

* Fix stale isRuleEdited state when checking for auto-save in RulePage onExit. 

* Move RulePage items validator to RuleEnum to simplify logic. 

* Save route general options expansion state for better UX. 

* Merge route rule with route options and add rule and genericList GoRoutes as sub-routes of routingOptions. Also, move save logic from PopScope to onExit in the rule GoRoute. 

* Refactor: GoRoute paths and names, removing redundant slashes. 

* Feat: add predefined rules modal. 

* Refactor: change port range separator from '-' to ':' to simplify GenericListPage and notifier logic by eliminating the need for conversion during read/write. 

* Refactor: use PerAppProxyPage instead of AndroidAppsPage for better UX; deprecating direct package selection in route rules. 

* Ui: improve toast positioning to prevent overlapping with main page elements. 

* Refactor: rename translation keys in i18n files. 

* Chore(i18n): restructure routing and route rule translation keys. 

* Feat(chain): add conduit pairing ID with localized translations. 
  _- Add conduitPairingId to Singbox Psiphon options for extra security and unblocker
- Implement preferences and UI for Conduit pairing ID in psiphon section
- Fix typo in extraSecurityProfileId preference key
- Add localized translations for 'Conduit pairing ID' across 10 languages
- Adhere to Material Design 3 style guide and preserve technical terms_

* Feat(chain): add chain options page, devtools configuration, and native dependencies. 

* Feat(ui): refine routing and core widgets for chain integration. 

* Feat(chain): initialize chain providers and integrate into quick settings. 

* Refactor: remove legacy WARP implementation and UI. 

* Feat(chain): implement state management and settings integration. 
  _- Add notifiers and data layer for the chain system
- Integrate chain options into config option repository and notifier
- Update core service to handle chain-based generation
- Connect chain preferences to application state_

* Feat(chain): implement chain quick settings, chain timeline, chain menu and more... 

* Feat(singbox): add foundational models and constants for chain functionality. 

* I18n: re-add missingConfig translation for all languages. 

* Refactor(profile): replace static profileOverride with dynamic generation. 

* Feat(db): migrate to v6 to replace profileOverride with dynamic generation. 

* I18n: add chain translations for other languages (other than en) 

* I18n: add chain translations for en. 

* Replace backgroud for dmg format. 

* Add background.png for macos dmg. 

* Update Podfile.lock. 

* Feat: migrate IconLauncher to liquid_glass and fix iOS simulator build. 
  _- Migrate IconLauncher to liquid_glass to resolve icon fading/transparency issues.
- Fix iOS build error on ARM64 simulators by correcting destination specifiers and architectures.
- Update CocoaPods dependencies and sync Podfile.lock._

* Improve dmg background hint (prevent window height bug) 

* Merge pull request #2062 from salmanmkc/patch-1. 
  _Update checkout action version in build.yml_

* Update checkout action version in build.yml. 

* Merge pull request #2041 from hanhan9449/main. 
  _fix: get error when the string len of title is less than 3_

* Merge pull request #2098 from idMysteries/patch-1. 
  _Added a Google Video link for connection testing_

* Added a Google Video link for connection testing. 

* Merge pull request #2099 from nimah79/main. 
  _Fix app freeze on the splash screen in Android 16+_

* Update vaydns. 



## v4.1.1 (2026-03-05)

#### New

* Add doc for dnstt. 



## v4.1.0 (2026-03-05)

#### New

* Add dnstt. 

* Add dnstt. 

#### Fix

* Test. 

* Set ir flag to shir. 

* Update linux-appimage-release to copy instead of move Hiddify.AppImage. 

* Update linux-prepare target to use linux-amd64-libs. 

* Delete bundled libstdc++ for Arch Linux compatibility in AppImage build. 

* Resolve shared_preferences conflict between portable and exe formats on Windows. 

* Remove timezone_to_country package. 
  _This package caused a black screen and prevented the app from running on the Windows (old) platform._

* Install fastforge and update PATH for Windows build. 

* Disable mux and remove geo-related logic. 

#### Other

* Merge pull request #1995 from veto9292/main. 
  _black screen and running issue on Windows | shared_preferences conflict between portable and exe on Windows | AppImage running on arch etc… | linux build in ci | add .AppImage release next to the tar | replace ir shir flag | add background for dmg format_

* Feat: replate dmg background image and & improve size and position. 

* Test ci. 

* Feat: removing country flag from regions text. 

* Feat: add raw AppImage support for linux. 

* Feat: implement region detection based on timezone and locale. 

* Update README_ru.md. 

* Update README_cn.md. 

* Update README_ja.md. 

* Update README_br.md. 

* Update README_fa.md. 

* Update README.md. 

* Centralize the star image. 
  _Added donation support section with links and details._

* Update README_ru.md. 

* Update README_cn.md. 

* Update star history chart in README_ja.md. 

* Update README_br.md. 

* Fix star history image. 

* Update README_ru.md. 

* Update README_cn.md. 

* Update donation link in README_cn.md. 

* Update README_ja.md. 

* Update README_br.md. 

* Fix donation link and star history chart source. 
  _Updated the donation link and corrected the star history chart image source._

* Update README.md. 

* Update qrcode reader lib to support 16kb page. 

* Refactor: update project configuration and clean up unused code. 

* Merge pull request #1929 from ChabanovX/add-column-exists-check. 
  _Add column exists check_

* Add test in migration that column check works properly. 

* Add column checks on 4to5 migration. 

* Rename column check for more explicit one. 

* Add `column_check` method inside db. 

* Merge pull request #1986 from salmanmkc/upgrade-github-actions-node24-general. 
  _Upgrade GitHub Actions to latest versions_

* Merge branch 'main' into upgrade-github-actions-node24-general. 

* Merge pull request #1985 from salmanmkc/upgrade-github-actions-node24. 
  _Upgrade GitHub Actions for Node 24 compatibility_

* Upgrade GitHub Actions for Node 24 compatibility. 

* Merge pull request #1959 from Enqvy/main. 
  _added tls fragmenting packet option_

* Added manual build (dont meant to be merged) 

* Feat: add manual Windows build workflow. 

* Added tls fragmenting packet option. 

* Merge pull request #1978 from veto9292/sync-slang. 
  _balancer-strategy | remove-mux-geo | sync-slang_

* Feat: update DNS translations for multiple languages. 

* Feat: add "enableFakeDns" translation for multiple languages. 

* Feat: add "redirectPort" translations for multiple languages. 

* Feat: add "directPort" translation to ar. 

* Feat: implement balancer strategy configuration and UI integration. 

* Feat: add balancer strategy translations for multiple languages. 

* Upgrade GitHub Actions to latest versions. 



## v4.0.5 (2026-02-20)

#### Other

* Better support for events. 



## v4.0.4 (2026-02-19)

#### New

* Add endpoint to json editor, 

* Add more inbounds(TPROXY, REDIRECT DIRECT) disable pause on desktop. 

* Add ios limits and fix workflow. 

* Better connection management. 

* Add up/down and active profile in android notification. 

* Add HiddifyRPC in android. 

* Add extra security mode. 

* Add fragment button. 

* Add remote config support. 

* Add better platform management. 

* Update the ios interface. 

* Add some more checks. 

* Add real active tag. 

* Upgrade flutter and libs. 

* Add quick setting, organize settings, fix reconnect bug, remove profile tab in mobile, use hiddifynextx forfetch profile in xray mode, update flutter. 

* Refactor configs to better visualisation. 

* Update ci. 

* Upgrade dependencies. 

* Redesign core interface. 

* Add detailed  ipinfo. 

* Redisgn ip panel. 

* Add auto start for mac. 

* Add support for auto start in macos. 

* Add org flag. 

#### Changes

* Remove platform widget. 

* Disable HTTP subscribe link as they create great issue. 

* Some refactor. 

#### Fix

* Issue in profile editor, better error display. 

* Issues. 

* Update build matrix to include Android and Windows targets. 

* Version issue. 

* Update step name for Flutter setup in build workflow. 

* Correct syntax for conditional in Flutter setup for arm64. 

* Update Flutter setup condition for non-linux-arm64 platforms. 

* Bug. 

* Prepare. 

* Remove unused variables for zip file path in windows release process. 

* Update app icon type to use stock icon for consistency. 

* Update AppImage build command to disable appstream and correct file move. 

* Downgrade `sentry_flutter` to remove jni dependency (avoids forced JDK installation) 

* Update AppImage post-processing steps and improve Docker volume mounts. 

* Update build targets for Android to include AAB format and fix windows-install-deps. 

* Sticky notif. 

* Update macOS version from 13 to 15 in build workflow. 

* Replace flutter_distributor with fastforge for macOS and iOS packaging. 

* Improve sh compatibility. 

* Change variable assignment from := to = for consistency in Makefile. 

* Update sed command definition for Windows compatibility. 

* Workflow. 

* Workflow. 

* Persistent data after uninstalling Windows EXE. 

* Issue in ios and imrpove stablity. 

* Android bug. 

* Notification AND VPN MODE  in android. 

* Font json editor. 

* Ios. 

* Per app proxy. 

* Tile service. 

* Windows build issue. 

* Typo. 

* Bugs and improvement. 

* Select tag bug. 

* Makefile path issue in Windows OS. 

* Linux installation. 

* Ios build. 

* Bug. 

* Interface change and warp crash. 

* Quicktile bug and update to singbox 10.3. 

* Bug? 

* Macos. 

* Macos build. 

* Emoji in profile and proxies. 

* No commit message. 

* Ios. 

* Ios interface. 

* Name changing. 

* Typos for ios. 

#### Other

* Merge branch 'new-design-v2' 

* Fix arm build. 

* Refactor: update InboundOptions fields and translations for direct and redirect ports. 

* Add naive. 

* Fix. 

* Update. 

* Merge pull request #36 from veto9292/new-design-v2. 
  _CI_

* Feat: add supported MIME types for app links on Linux AppImage. 

* Refactor: rename macOS and iOS install dependencies targets and update activation command. 

* Speedup ci. 

* Merge. 

* Feat: enhance logging in Makefile with color-coded output. 

* Feat: add post-processing for Windows portable zip release. 

* Fix CI: "copy to out" for "windows" 

* Fix CI: Copy to out Windows. 

* Fix CI: skipping chmod for tar. 

* Fix CI: NDK version. 

* Fix CI: linux AppImage build. 

* Fix CI: linxu AppImage build. 

* If: REQUIRED_VER in Makefile. 

* Update: hiddify-core.diff. 

* Generate: proto files. 

* Add protoc_plugin activation to linux-install-deps. 

* Fix CI "Build platform" 

* Fix CI "Setup dependencies" 

* Fix connection change issue and more and more optimisation. 

* Update psiphon add new dns manager, fix ios ipv6 issue. 

* Add proxy usage bytes, psiphon and more and more. 

* New balancer approach. 

* Better proxy,fix ios. 

* New add amnezia, wiregaurd raw config, wiregaurd noise. 

* Add inner proxy link, add debounce. 

* Revert makefile. 

* Fixes and improvements. 

* Update ios. 

* Better android vpn service start and fix bugs. 

* Update android codes to latest singbox. 

* Update macos. 

* Update fultter. 

* Merge. 

* Merge pull request #34 from veto9292/small-fix/fastforge-apk-release. 
  _fastforge migration (android, windows, linux) | storage and path | format codebase | upgrade flutter | flutter discontinued package | dart style | restore window state on Desktops | fastforge release-apk (small fix)_

* Merge remote-tracking branch 'h/new-design-v2' into small-fix/fastforge-apk-release. 

* Remove forgotten test parameter. 

* Implement window state persistence and position validation - Added `saveWindowState` to persist window size, position, and maximized state. - Added `initWindowState` to restore window bounds with safety checks. - Implemented `checkWindowVisibility` to prevent off-screen startup in multi-monitor setups. 

* Calling saveWindowState in onWindow (Resized, Moved, Maximize, Unmaximize) methods. 

* Add window (position, size, maximize) preferences to general_preferences. 

* Relocate 'window silent start' logic to window_notifier.dart. 

* Installing 'screen_retriever' package. 

* Format .dart files. 

* Fix dart formatter width. 

* Replace flutter_markdown with flutter_markdown_plus and update version in pubspec.yaml; adjust pubspec.lock accordingly. 

* Upgrade Flutter and SDK versions; update NDK and Kotlin plugin versions; refresh package dependencies in pubspec.lock. 

* Added 'Hiddify Dev Windows Portable' config to launch.json for easier testing and development of the Windows Portable version. 

* Migrate release builds to fastforge and overhaul Linux/Docker systems. 
  _This major update migrates all release pipelines (except macOS/iOS) to fastforge and completely overhauls the Linux build process.

### Migration to fastforge
- Migrated all release commands to fastforge for consistency and better management.
- Replaced legacy build scripts with fastforge commands for Windows, Linux, and Android.
- Android APK/AAB builds now utilize fastforge instead of raw commands.

### Linux Build Refactor
- Introduced `linux-release-docker` command.
- Updated `linux-release-appimage` with new post-build scripts.
- Implemented `Linux Install Deps` script:
  - Automatically prepares the environment (Ubuntu/WSL).
  - Clones Flutter SDK from GitHub (stable branch) instead of downloading the archive.
  - Checks out the specific Flutter version defined in `pubspec.yaml` using `Linux Flutter Sync`.
  - Installs required dependencies from `linux_deps.list`.
- Rewrote AppImage packaging:
  - Manually constructs the AppImage directory structure.
  - Injects a custom `AppRun` script.
  - Implements a self-contained portable data structure:
    - Creates `hiddify.appimage.home` directory alongside the AppImage.
    - Stores configuration and user data within this directory to keep the system clean.

### Dockerized Build System
- Added `linux-release-docker` for building Linux artifacts without a local Linux environment.
- Caches Flutter SDK and Pub packages via Docker volumes to speed up subsequent builds.
- Outputs artifacts to `dist_docker` directory on the host machine.

### Windows Improvements
- Updated `windows-release-zip` to include the `portable` environment variable for portable builds.

### Other Changes
- Added `linux_deps.list` to centralize dependency management.
- Added `linux-flutter-sync` to `linux-prepare` command.
- Introduced `LINUX_DEPS` variable to extract package list from `linux_deps.list`.
- Introduced `REQUIRED_VER` variable to extract Flutter version from `pubspec.yaml`.
- Added `linux-flutter-sync` command to ensure the installed Flutter version matches `pubspec.yaml`._

* - Update getDatabaseDirectory to support portable mode based on the `` env var. - Create 'hiddify_portable_data' in the app directory if running in portable mode. - Add 'checkDirectoryAccess' to verify read/write permissions for the portable data folder. - Fallback to the default system path if write access to the portable directory is denied. 

* - Add  environment variable to identify the Windows portable version - This variable is set during the 'windows-release-zip' build process. 

* On Linux, left-clicking the tray icon opens the context menu instead of triggering `onTrayIconMouseDown`. Added a "Dashboard" menu item as a workaround to allow users to open the app window. 

* - Ignore MSIX self-signed keys to prevent accidental commit of secrets - Add dist_docker directory (Docker build output) to ignored paths. 

* - Enable Linux artifact building without requiring a local Linux environment (e.g., WSL or native Ubuntu) - Designed to be executed via the 'linux-release-docker' command in the Makefile. 

* Add some comments. 

* Pin Flutter SDK version and register new icon asset - Explicitly define Flutter SDK version in pubspec.yaml for consistency. - Note: This version is critical as it is parsed by Makefile and Dockerfile to setup the build environment. - Add 'ic_launcher_border.png' to the assets list. 

* Created a dedicated list file for Linux dependencies and integrated it into both Dockerfile and Makefile. 

* Switched to C++17 to ensure better compatibility with modern libraries and potential future dependencies. 

* Add some comments. 

* Update AppImage configuration in make_config.yaml - Remove app_run_file parameter (AppRun is now injected post-build) - Fix icon path - Update AppRun: Add install_integration to setup icons and create local .desktop entry with correct Exec path - Ensure index.theme creation if missing. 

* Update deb configuration in make_config.yaml - Add comments for supported_mime_type parameter - Add user data cleanup script to postuninstall_scripts - Update postinstall_scripts to set StartupWMClass to app.hiddify.com and remove conflicting hiddify.desktop from .local. 

* We decided to remove RPM packaging for the following reasons: - Flutter officially supports Debian-based systems only. - Persistent issues with dependency linking. - High maintenance overhead (requires Fedora environment setup). - Successful builds do not guarantee runtime stability on Red Hat-based systems. 

* Update MSIX config in make_config.yaml - Complete the list of supported languages - Add commented-out parameters for self-signed certificate. 

* Update exe configuration in make_config.yaml - Update publisher_url from hiddify-next to hiddify-app - Fix app_icon.ico path - Complete list of setup locales - Remove redundant 'executable_name' and 'output_base_file_name' parameters. 

* Synchronizing main_prod.dart with main.dart. 

* Removing "distribute_options.yaml" because we are using "fastforge package" command and "distribute_options.yaml" is realated to "fastforge release" command. 

* Fixing riverpod issue with adding "agreed" parameter to recurcise method (applyConfigOption) and using this paramter instead of reading provider state in next call. 

* Small fix/ using _prefs instead of ref.read. 

* "not important" formating text for better understaning changes in next commits. 

* Renaming db name and import path. 

* Removing "DbV1" provider and renamign "DbV2" to "Db" 

* Renaming "db_v2" to "db" and using this "db" as main database by adding onUpgrade and increasing "schemaVersion" to 5 and fixing directory issue by adding "native" parameter to "driftDatabase" method. 

* Generation new steps.dart for new database. 

* Removing migration helper for copying data from "db_v1" to "db_v2" 

* "not important" formating text for better understaning changes in next commit. 

* Updating "test\drift". auto generated with drift_dev. 

* Moving "db_v1" schemas to "schemas\db" and generation "schema_v5" 

* Removing "db_v2" and rename "db_v1" to "db" 

* Merge branch 'new-design-v2' into remove/geo-assets. 

* Update release files. 

* Improve notification AND VPN MODE  in android. 

* Merge pull request #30 from veto9292/remove/geo-assets. 
  _Remove/geo assets_

* Removing "get-geo-assets" target from "Makefile" 

* Removing "MissingGeoAssets" from "ConnectionFailure" 

* Moving "GeoAssetType" to "db_v1" 

* Removing translations related to "geo-assets" 

* Removing lib\features\geo_asset. 

* Merge pull request #29 from veto9292/fix/reported-issues-v1. 
  _Fix/reported issues v1_

* Update/test file. auto generated with drift_dev. 

* Update/ using DbV2 instead of AppDatabase. 

* Comment geo asset data 'mapper | source' 

* New/ run db migration from v1 to v2 in bootstrap. 

* New/ db migration helper from v1 to v2. 

* Improve/ renaming. add dbV2 provider. 

* New/creating db_v2 that equals db_v1 v5 schema. downgrade db_v1 to v4 schema. merging tables logics with db logics. 

* Update/schemas move db schema to new location and regenerate db_v1 schema_v4. 

* Update/build.yaml add 'db v2' path to drift_dev. changing drift_dev path (schema_dir, db_v1). 

* Fix/ with the new version of go_router, there is no need to add a navigatorKey to StatefulShellBranch to preserve its state. 

* Small fix/warnings "unnecessary_underscores" 

* Fix/ fixing prevent closing branch issue... removing "back_button_interceptor" and "prevent_closing_branch.dart"... upgrading go_router to 16.2.4 and using "PopScope" instead of "back_button_interceptor" package. 

* Small fix/ add: Warp, Fragment, and Padding icons in Settings option. Change the icon for the 'Padding-Size' option. 

* Update macos. 

* Merge pull request #28 from veto9292/chore/upgrade-flutter-version. 
  _Chore/upgrade flutter version_

* Resolve dependency conflicts for Flutter upgrade. 
  _Upgraded development dependencies to support the Flutter SDK migration
from version 3.32.5 to 3.35.4 and resolve version solving failures._

* Merge pull request #27 from veto9292/feature/i18n-refactor. 
  _Feature/i18n refactor_

* Small fix/ update pages.profiles.updateSub to updateSubscriptions. "Update connection profiles" => "Update subscriptions" 

* Refactor(localization): Sync codebase with new i18n structure. 
  _This commit adapts the application's source code to the newly restructured and renamed translation files. It ensures all UI text is correctly referenced and improves how feedback messages are handled.

- Updated all translation keys throughout the source code to align with the new nested structure.
- Added and corrected translations for user-facing toasts to provide appropriate success and failure feedback (e.g., for import/export actions).
- Implemented logic to display newly added translations where they were previously missing._

* Refactor(i18n): Restructure and clean up localization files. 
  _- Restructured keys into a feature-based nested format for better maintainability.
- Renamed files from strings_[locale] to [locale].i18n.json to fix tooling warnings.
- Removed the unused Sorani Kurdish (ckb) locale._

* New/ auto generated by "dart run slang configure" 

* Upgrade/ slang(4.4.0 to 4.5.1) slang_flutter(4.4.0 to 4.8.0) 

* Update workflow. 

* Merge branch 'new-design-v2' of ssh://github.com/hiddify/hiddify-next-ios into new-design-v2. 

* Merge pull request #26 from veto9292/fix/reported-issues. 
  _Fix/reported issues_

* Small fix/ profile_parser_test file was updated based on the changes in 'ProfileParser' 

* Update/ Improved UI/UX and aligned it with the manual section of the 'Add Profile' modal. 

* Update/ using loadingState instead of (save, update, delete & isBusy). ProfileDetailsPage is now used only for editing. The profile_details_notifier was completely rewritten, and the logic for applying and saving changes has been greatly simplified. 

* Update/ using Material icons instead of FluentIcons. 

* Update/ UI improvment. 

* Delete profile_local_override.dart. 

* Small fix/ using Material Icons instead of Cupertino Icons. 

* Update, fix/ fixed 'Free' profiles not updating and made minor changes to align with AddProfileNotifier.addManual. 

* Update, fix/ using Material icons instead of FluentIcons. Fixed the bottom sheet not closing when showing profileDetails. 

* Update/ rename method and use url to upsert. 

* Update/ rename methods. 

* Small fix. 

* Update/ moved part of the deleteProfile logic to ProfileDataSource. replaced the abortConnection method with toggleConnection. 

* Update/ updated AddProfileNotifier methods. added a Tile for isAutoUpdateDisable and to display the auto-update status. made minor changes to the Add button logic. 

* Update/ prevented error display on HTTP request cancellation. removed commented-out code. separated profile addition methods (addClipboard, addManual). rewrote the add method based on profileRepository changes and removed the renaming logic. canceled the request when AddProfileNotifier is disposed. 

* Update/ added profileParser and removed httpClient from the profileRepository's input parameters, adding profileParser as the new input parameter. 

* Update/ removed the local-override logic that was previously added to watchActiveProfile for preserving userOverride. added renaming logic to the insert operation; if a name is duplicated, random numbers are appended to the end (using getByName) so the user can differentiate. added logic to check for a profile's existence before editing. to manage the active profile during deletion, the isActive parameter is received. If the profile being deleted is active, another profile is selected as active after its removal. 

* Update/ passing the profile object to connect and reconnect. 

* Update/ parameters of the connect and reconnect methods were changed for simplicity. Commented-out code was removed. applyConfigOption was rewritten to align with the profileOverride changes. 

* Refactor/ deleted methods include (getByName, addByUrl, updateContent, addByContent, updateSubscription, add, patch, fetch). upsertRemote: Handles both creation and updating of remote profiles from a single entry point. It checks for an existing profile via URL to prevent duplicates. addLocal: Allows for creating profiles directly from local string content. offlineUpdate: Enables offline modifications by re-parsing the profile with new content while preserving existing headers. validateConfig: The logic has been updated to correctly handle and apply configuration overrides, which were previously ignored. removed the 'http_client' dependency from the repository. This responsibility has been moved to the 'profile_parser' to better separate concerns. a previously public field has been made private. the 'setActive' and 'deleteById' methods have been formally defined in the abstract interface. 

* Refactor/ converts the static 'ProfileParser' into a service class with access to Riverpod's 'ref'. adds 'addRemote', 'addLocal', 'updateRemote', and 'offlineUpdate' methods using 'fpdart'. moves profile download logic from 'profile_repository' to 'ProfileParser' and rewrites it with 'fpdart'. adds error handling for user-cancelled downloads. reads 'useXrayCoreWhenPossible' directly from 'ref' instead of passing all settings. changes the 'parse' method's input to 'ProfileEntity', simplifying the return logic with 'profile.map'. updates the name parser hierarchy to use the link protocol as a fallback. adds logic to disable profile auto-updates via user override. 

* Remove/ move 'protocol' method from 'link_parsers' to 'profile_parser' 

* Update/ removed 'toEntry' and 'subInfoPatch' methods from 'ProfileEntity'. added 'toInsertEntry' and 'toUpdateEntry' methods and replaced 'map' with 'switch'. added 'userOverride' and 'populatedHeaders' to the 'toEntity' method and renamed 'testUrl' to 'profileOverride'. 

* Update/ renamed 'testUrl' to 'profileOverride'. added a default value of 'Duration.zero' to 'updateInterval'. add/ added 'userOverride' and 'populatedHeaders' to the remote and local models. added a 'UserOverride' model with a version structure to ensure backward compatibility in the future. added isAutoUpdateDisable with default(false) to 'userOverride' 

* Update/ changes to 'ConfigOptionRepository' class: made 'getConfigOptions' private. renamed method 'getFullSingboxConfigOption' to 'fullOptions'. added method 'fullOptionsOverrided', which applies 'profileOverride' to the 'config options' before they're sent. improved error handling with 'fpdart'. 

* Update/ add 'ConfigOptionFailure' to 'ProfileFailure.invalidConfig' parameters to easily convert 'ConfigOptionFailure' to 'ProfileFailure'. add 'cancelByUser' for when an HTTP request is cancelled by the user(this helps to distinguish the error and prevent its display) 

* Update/ add 'ConfigOptionFailure' to 'ConnectionFailure.invalidConfigOption' parameters to easily convert 'ConfigOptionFailure' to 'ConnectionFailure' 

* Update/ schema_v5 test file(auto generated by drift_dev) 

* Delete/ old drift test files. 

* Update/ adding columns(userOverride, populatedHeaders) to profile table in db. renaming test_url column to profileOverride. app_database.steps.dart & drift_schema_v5.json is auto generated by drift_dev. 

* Update/ en, fa translations. add(general.auto, profile.add.disableAutoUpdate, failure.profiles.canceledByUser). update(profile.detailsForm.updateInterval). 

* Update/ supporting deselected state for Per-app porxy apps in UI. 

* Update/ bump target/compileSdk to 36; align AGP/Kotlin. 

* Fix/ deprecated warning. 

* New/ apps auto selection modal. features: auto update, reset to default, changing update interval, enable or disable auto-selection, perform now. 

* Update/ using db for managing state. moving and removing providers. adding shareOnGithub to notifier. removing installed apps notifier provider. 

* Update/ notifying user and disabling auto-selection after a region change. 

* New/ activating and managing the per-app proxy auto-selection service. 

* New/ managing loading for asynchronous operations. 

* New/ this service is initialized in app.dart and is responsible for auto-update functionality for auto-selection feature. It is also in charge of updating the active list in prefs. 

* Update/ new sort logic with 4 priority. using hooks for getting and managing installed apps. auto sort feature. adding scroll to top feature. adding loading for share to all. adding FAB for auto selection modal. 

* Fix/ AppProxyMode not found error. 

* New/ AppProxyDao is for interacting with the AppProxyEntries table. 

* Update/ change return types from List to Set. removing share method from repository. renaming methods. using AppProxyMode instead of PerAppProxyMode. 

* New/ appProxyDataSourceProvider. 

* New/remove/ adding AppPackageInfo as a replacement for InstalledPackageInfo to store installed apps. 

* New/ per_app_proxy_backup model is used for import & export. 

* New/ adding AppProxyMode alongside PerAppProxyMode; the difference is the lack of an off state. 

* New/ PkgFlag, managing bit-flags for selected apps in per-app-proxy. 

* Update/ import UI and logic for add_profile_modal.dart. 

* New/update/ moving per_app_proxy_include_list & per_app_proxy_exclude_list to Preferences. adding auto_apps_selection_update_interval & auto_apps_selection_last_update. renaming autoSelectionAppsRegion to autoAppsSelectionRegion. 

* New/ drift migration test files (generated by drift_dev) 

* Add/update/fix/remove/ adding AppProxyEntries to db tables, fixing AppDatabase constructor, adding from4To5 and increasing schemaVersion to 5, generating drit_schema_v5 with drift_dev, removing database_connection.dart. 

* New/ app_database.steps.dart generated by drift_dev. 

* Move file/ moving drift schema from schemas\ to schemas\app_database. 

* New/ adding AppProxyEntries to db tables. 

* Fix/ adding translationsProvider to bootstrap. 

* Update/ en, fa translations new: autoSelection(performNow, resetToDefault) network.share(alreadyInAuto) update: network(clearSelection) autoSelection(dialogTitle, msg, success, regionNotFound) network.share(emptyList) 

* Update/ adding database and schema dir to drift_dev in build.yaml. 

* New/ drift migration test files (generated by drift_dev) 

* Adding method to RuleEnum for getting index of key. 

* Updating en, fa translations. Using " instead of ( for autoSelection.dialogTitle. Adding positiveBtnTxt to per-app proxy share dialog. 

* Improving error management and preventing possible crash for auto_selection_repository. 

* Changing text "Share" to "Share To All" in per-app proxy. 

* Displaying a notification dialog before sharing selected apps. 

* Updation en, fa translations Adding title, dialogTitle, msg to settings.network.share. 

* Merge branch 'fix/reported-issues' of https://github.com/veto9292/hiddify-next-ios into fix/reported-issues. 

* Suggesting auto selection apps when changing region. 

* Improving naming and logic in 'per_app_proxy_page.dart' and adding auto selection, share, import/export to the menu, sorting selected items, using menu for mode selection, setting 'hideSystemApps' with a chip. 

* Improving naming and logic in 'per_app_proxy_notifier.dart' and adding methods (share, clearSelection, autoSelection, export clipboard/file, import clipboard/file). 

* Add auto selection data provider and repository To get the list of proxy/bypass applications from GitHub and share the selected list as an issue. 

* Removing per_app_proxy_data_providers & per_app_proxy_repository Instead, the `installed_apps` package is used. 

* Using MenuAnchor instead of PopupMenuButton in settings_page. 

* Updating en & fa translations adding (import, export, share) to general adding (autoSelection, share, import, export) to setting.network. 

* Adding 'auto_selection_apps_region' to 'general_preferences.dart' 

* Changing the order of buttons in ConfirmationDialog. 

* Renaming 'okText' to 'positiveBtnTxt' for confirmation dialog. 

* Merge pull request #25 from veto9292/fix/reported-issues. 
  _Fix/reported issues_

* Merge branch 'new-design-v2' into fix/reported-issues. 

* Better log page, upgrade to flutter 3.32.4. 

* Merge branch 'new-design-v2' of ssh://github.com/hiddify/hiddify-next-ios into new-design-v2. 

* Merge pull request #24 from veto9292/fix/reported-issues. 
  _Fix/reported issues_

* Merge. 

* Merge branch 'new-design-v2' of ssh://github.com/hiddify/hiddify-next-ios into new-design-v2. 

* Merge branch 'new-design-v2' of ssh://github.com/hiddify/hiddify-next-ios into new-design-v2. 

* Update flutter. 

* Fixing setSkipTaskbar in macOS and renaming WindowNotifier methods. 

* Updating  window_manager & tray_manager packages. 

* Remove experimental feature references from settings pages and related files. 

* Renaming 'inbound_options.dart' to 'inbound_options_page.dart' 

* Using 'profileDataSourceProvider' instead of 'profileRepositoryProvider' in 'active_profile_notifier.dart' to prevent redundant builds. 

* Removing 'distinct()' from 'profile_repository.dart' and adding it to 'profile_data_source.dart' to prevent emitting extra events. 

* Removing 'async' from 'SingConfigOption' and using watch instead of read. 

* Removing extra file. 

* Preventing redundant builds in 'routing_config_notifier.dart' when the last profile is deleted and 'Breakpoint' is 'isMobile'. 

* Fixing SideBarStatsOverview issue. 

* Removing 'flutter_adaptive_scaffold' and using Flutter SDK. Updating logic related to 'Breakpoint'. 

* Using 'Breakpoint' instead of Breakpoints in 'flutter_adaptive_scaffold' method. 

* Using 'Breakpoint' instead of Breakpoints in 'flutter_adaptive_scaffold' method. 

* Removing 'branchNavKey' and using new 'Breakpoint' logic instead of 'isSmallActive'. 

* Updating 'ActiveBreakpointNotifier' update logic. 

* Renaming 'is_small_active' to 'active_breakpoint_notifier'. Adding 'Breakpoint' class for storing breakpoint and helper methods for detecting the active breakpoint. Changing 'ActiveBreakpointNotifier' output to 'Breakpoint' and adding a provider named 'isMobileBreakpoint'. 

* Commenting out 'PopupCountNotifier'. 

* Using 'rootNavKey' instead of 'branchNavKey'. 

* Using 'rootNavKey' instead of 'branchNavKey' and commenting out 'PopupCountNotifier' methods. 

* Removing flutter_adaptive_scaffold from pubspec. 

* Updating Flutter to 3.32.5 and upgrading pub. Updating intl to 0.20.2. Solving pub get issue by adding humanizer version 3.0.1 instead of getting from GitHub. 

* Organizing per app proxy page. 

* Fix import and use read instead of watch. 

* Unifying the status bar and system navigation bar color with the scaffold color. 

* Fixing profile disappearance (when the profile being updated is selected as the active profile) 

* Improving popup hiding nav bar animation(temporary) 

* Fixing Segmented Button UI in Quick Setting Modal. 

* Fixing routing config rebuilding when deleting profile. 

* Fixing bottom sheet overlapping with keyboard. 

* Fix warp secure lable for connection button. 

* Improve warp generation toast, merge warp loading logic in warp_option_notifier.dart. 

* Improve out animation for bottom sheet when popup is showing. 

* Fix toast direction, removing context from "in_app_notification_controller", add dismissAll() to _show. 

* Removing toast handler from "profiles_modal" and "profiles_page", move toast handler for success or failure profiles update to "profiles_update_notifier" 

* Preventing redundant builds by removing duplicate events from the stream and using "hasAnyProfileProvider" in routing_config_notifier.dart. 

* Adding ToastificationWrapper for showing toast without context. 

* Renaming and organizing files and classes related to "Profiles" 

* Merge pull request #23 from veto9292/fix/reported-issues. 
  _Fix/reported issues_

* Move popup_count_notifier from dialog_notifier to dedicated file. 

* Rename riverpod_listenable to refresh_listenable. 

* Remove disabled parameter from SideBarStatsOverview. 

* Removing unnecessary files. 

* Remove CustomAlertDialog from alerts.dart (move it to the dialog/widgets) 

* Using dialog notifier, using new global key. 

* Fix bottom sheet typo, rename root nav key. 

* Merge config options with settings feature. 

* Rewriting all items in settings, adding icons, organizing folder structure and files. 

* Rename settings_repository to battery_optimization_repository. 

* Fix imports. 

* Fix imports. 

* Fix imports. 

* Move WarpLicenseDialog.dart to dialog\widgets, fixing import warning dialog_notifier.dart. 

* Move quick settings modal to botto_sheets\widgets, fixing import warning in bottom_sheets_notifier.dart. 

* Show toast instead of dialog for warp success generation. 

* Fix platform_settings_notifier async issue, applying name changes, manage loading state, rewriting platform_settings_tiles and fixing loading. 

* Rename settings_repository to battery_optimization_repository rename settings_data_providers to battery optimization_provider move files. 

* Using dialog notifier, moving SettingTextDialog to dialog/widgets. 

* Using dialog notifier moving SettingsRadioDialog to dialog/widgets. 

* Using dialog notifier, moving setting_checkbox to dialog/widgets. 

* Using dialog notifier. 

* Using dialog notifier. 

* Using dialog notifier. 

* Moving proxy-info dialog to the dialog notifier, using goNamed. 

* Fix bottom sheet typo, using goNamed, using dialog notifier. 

* Using dialog notifier, add ref to _launchUrlWithCheck method. 

* Renaming ProfilesOverviewPage to ProfilesPage, fix bottom sheet typo, use context.goNamed, removing autoImplyLeading "becase routing is fixed" 

* Using dialog notifier. 

* Using dialog notifier. 

* Fix imports. 

* Fix ref and imports. 

* Using dialog notifier. 

* Using dialog notifier. 

* Set return type for dialog. 

* Renaming LogsOverviewPage to LogsPage, use AppBar instead NestedScrollView. 

* Add const to constructor, romoving SafeArea to solve UI issue,  preventing operations during loading. 

* Commenting unused widget, fix bottom sheet typo. 

* Remove showAddProfile and url parameter from HomePage this logic is moved to the redirect in routing-config-notifier. 

* Using dialog notififer, remove showExperimentalNotice "moved to dialog notifier" 

* Using dialog notifier, move showExperimenNotice logic to dialog-notifier. 

* Fix import. 

* Using dialog notifier, changing icons, dynamic icon for theme mode. 

* Fix imports, using dialog notifier. 

* Fix imports, set return type for showing dialog. 

* Fix imports. 

* Move new_version_dialog.dart to lib\core\router\dialog\widgets. 

* Fix ref warning. 

* Move about_page.dart to lib\features\about\widget. 

* PreventClosingApp in routing_config_notifier.dart is used for preventing the branch from closing. It transfers the user to Home route after preventing the closing. 

* Is_small_active.dart IsSmallActive is true when the breakpoint is in the small range, and false otherwise. app.dart Updating the router provider. Assigning a value to IsSmallActive. useEffect has been used for improving performance. 

* CustomTransition is used for adding animation to pages in routing_config_notifier.dart. The purpose of creating this class is to prevent boilerplate code. 

* RoutingConfigNotifier returns a RoutingConfig which is used for updating rConfig in GoRouterNotifier. The structure of routes is defined in RoutingConfigNotifier. The redirect method is defined in RoutingConfigNotifier. By listening to other providers, a new list of routes can be returned dynamically. 

* An instance of RefreshListenable is passed to refreshListenable in GoRouterNotifier. If the notifyListeners method is called, the anonymous redirect function in RoutingConfig is executed. By using ref, a specific provider is listened to, and if it changes, the provider's value is stored globally in a variable, and notifyListeners is called. 

* GoRouterNotifier creates the GoRouter instance that is passed to MaterialApp.router. It holds a RoutingConfig within itself, which gets its value updated by listening to RoutingConfigNotifier. With changes to RoutingConfig, the app's routes will change dynamically. 

* Move dialogs from project to lib\core\router\dialog\widgets fix navigation logic for dialogs add translations. 

* Adding the _show method for managing the number of popups, reducing boilerplate code, and managing context move all dialog to this notifier explicitly specifying a return type. 

* Fix typo(buttom to bottom), adding the _show method for managing the number of popups, reducing boilerplate code, and managing context. 

* Fix import, fix Ref warning, remove "error dialog", changing context that are used for displaying toast. 

* Fix warning/ Ref, import, async. 

* My_adaptive_layout.dart is a shell for the main navigator which is used inside StatefulShellRoute in go_router shell_route_action.dart, which stores information related to each action in my_adaptive_layout.dart. 

* Move my_app_links.dart to lib\core\router\deep_linking. 

* Remove/ app_router.dart, router.dart, routes.dart. 

* New/ move url_protocol to lib\core\router\deep_linking\url_protocol. 

* Update/ translations(en, fa) general.save general.close unknownDomains.title unknownDomains.youAreAboutToVisit unknownDomains.thisWebsiteIsNotInOurTrustedList. 

* Add/ back_button_interceptor package to pubspec, update AndroidManifest (platform-specific setting) 

* Update go_router and flutter_adaptive_scaffold packages, remove go_router_builder package. 

* New/ show "qr dialog" for "allow connection from LAN" 

* Improve/ add comment for network_info_plus package. 

* Add/ network_info_plus package. 

* Small fix/ profile tile radius issue. 

* New/ merge warp license aggrement, seprate warp options logic, move license agreement to connection button and connection repo and more... 

* New/ add missing warp license to connection_failure. 

* Small fix/ warnings & rename testUrl to override. 

* Improve/ add showWarpLicense & showWarpConfig dialog to dialog_notifier. 

* Add translations/ failure.warp.missingLicense & missingLicenseMsg. 

* Small fix/ rename testUrl to override. 

* Fix/ warp license agreeement focus, rename intro page const. 

* Improve/ focus logic for intro page. 

* Fix/ adding a timer for syncing status with changes outside the app. 

* Small fix/ add gap to app bar actions. 

* Small fix/ add gap to app bar action. 

* Fix/ fix warnings, fix focus issue, removing extra code related to focus management. 

* Small fix/ settings_inpu_dialog warnings. 

* Fix slider focus for settings_inpu_dialog.dart SettingsSliderDialog. 

* Small fix/ add-profile slider focus. 

* Fix/ prevent scope switch while overlay is displayed. 

* Remove/ add_manual_profile_modal.dart. 

* Fix/ focus issue for adaptive-scaffold, add keyboard const, fix adaptive_root_scaffold warnings. 

* Small fix/ connection button focus color. 

* Small fix/ improve home_page logic and ui. 

* Fix/rewrite intro_page & fix rich text focus, remove _dynamicRootKey, add intro const. 

* Small fix/ hide adaptive scaffold from intro, fix warnings for routes.dart. 

* Fix/ merge add profile with manual modal(logic & ui), fix cancel for manual. 

* Small fix/ config_options_page(async await) 

* Small fix/ warning(use StringBuffer instead of String) 

* Small fix/ import warning. 

* Small fix/ log message. 

* Package update/ launch_at_startup. 

* Small fix/ fix waring for config_options_page. 

* Merge pull request #22 from veto9292/fix/reported-issues. 
  _Fix/reported issues_

* Small fix/ update profile_parser_test. 

* Small fix/ free profile typo. 

* Merge pull request #21 from veto9292/fix/reported-issues. 
  _Fix/reported issues_

* Small fix/ neededFeatures(warp to warp_over_proxies) 

* Fix/ free profile typo. 

* New/ overriding profile name and options locally and remotely(profile, fragment, name) 

* Update. 

* Update core. 

* Update flutter. 

* Update pipeline. 

* Change default connection test url to apple. 

* Merge branch 'new-design-v2' of https://github.com/hiddify/hiddify-next-ios into new-design-v2. 

* Merge pull request #20 from veto9292/fix/reported-issues. 
  _Fix/reported issues_

* Small fix/ prefer_const_constructors. 

* Small fix/ prefer_final_locals. 

* Small fix/ remove commented imports. 

* Small fix/ remove unused_import. 

* Fix/ UI blocking during connection. 

* Feature/ support for enable-warp in profile headers. 

* Improve/ sync tray begavior in macOS with other Desktops. 

* Improve/ add support for custom scheme in flutter. 

* Setup/ add schemes for Windows. 

* Setup/ add schemes for Linux. 

* Setup/ add schemes for macOS. 

* Setup/ add schemes for iOS. 

* Setup/ add schemes for Android. 

* Feature/ ability to delete active profile. 

* Improve/ show sort profile dialog. 

* Small fix/ format source code, fix warning. 

* Small fix/ 'no active profile' dialog boxConstraints. 

* Moving interrupt handling in proxy reception to core. 

* Update to fultter 3.29.3. 

* Add profilename in start. 

* Merge branch 'new-design-v2' of https://github.com/hiddify/hiddify-next-ios into new-design-v2. 

* Merge pull request #19 from veto9292/fix/reported-issues. 
  _Fix/reported issues_

* Small fix/ tray manager logic, bootstrap import. 

* Fix tray_manager, logic rewrite. 

* Fix proxy_overview_page performance issue, improve UI. 

* Hide back button for profiles_overview_page. 

* Improve ux and logic for add_profile_modal by showing region specific message (translation changed) 

* Custom scheme setup for registration in Windows OS (unpackaged app) 

* Setup app_links for flutter, merge app_links with go_router. 

* Setup app_links package for Linux. 

* Setup app_links package for macOS. 

* Setup app_links package for Windows OS. 

* Improve performance. 

* Add upload to app-draft. 

* Improve windows luncher. 

* Merge branch 'new-design-v2' of https://github.com/hiddify/hiddify-next-ios into new-design-v2. 

* Merge pull request #18 from veto9292/fix/reported-issues. 
  _Fix/reported issues_

* Create custom_text_scroll, fix ButtonSegment over flow. 

* Fix loading height for add_profile_modal. 

* Justification is not possible, remove WrapAlignment.spaceBetween. 

* Remove percent_indicator_premium, fix profile_tile RemainingTrafficIndicator. 

* Fix per_app_proxy performance issue. 

* Remove protocol_handler from Windows and macOS. 

* Fix macos. 

* Merge branch 'new-design-v2' of https://github.com/hiddify/hiddify-next-ios into new-design-v2. 

* Merge pull request #17 from veto9292/fix/reported-issues2. 
  _Fix/reported issues2_

* Fix deep link query-parameter. 

* Fix go router refreshListenable. 

* Handle deep link with go router. 

* Remove protocol_handler, deep_link_notifier. 

* Fix bottom sheets padding. 

* Fix per app proxy error. 

* Edit routes location. 

* Fix canChangeOption. 

* Fix ChoicePreferenceWidget enable (Enable WARP/Detour Mode) 

* Hide auto generated back button for settings page. 

* Return to home page from settings page when back button pressed. 

* Improve ux, preventing back when user intent to work with slider. 

* Preventing delete selected profile. 

* Update deoebdebcies. 

* Merge pull request #15 from veto9292/fix/reported-issues. 
  _fix reported issues and add en, fa translations_

* Fix reported issues and add en, fa translations. 

* Improve android stability. 

* Upgrade flutter to 3.29.1. 

* Update ios macos. 

* Merge pull request #14 from veto9292/fix/proto-and-sentry. 
  _Fix/proto and sentry_

* Remove protoc_builder. 

* Add .sentry-native to .gitignore. 

* Delete .sentry-native folder. 

* Fix route_rule.pb.dart import. 

* Merge pull request #13 from veto9292/feature/route-rule. 
  _Feature/route rule_

* Route rule(not complete) 

* Add route rule regex validators. 

* Add riverpod_observer for better debugging. 

* Config-option file import/export. 

* Custom okText for confirmationDialog and fix content constraints. 

* Add package to pubspec.yaml(file_picker, installed_apps, recase) 

* Fix android. 

* Move proto to core. 

* Merge pull request #12 from veto9292/fix/add-profile. 
  _empty region in free config mean all, fix grid crossAxisCount for single item_

* Empty region mean all, fix grid crossAxisCount for single item. 

* Merge pull request #11 from veto9292/update/add-profile. 
  _update/add_profile_modal_

* Update/add_profile_modal add/free profiles to add_profile_modal remove/http package from pubspec.yaml. 

* Merge pull request #8 from veto9292/fix/makefile. 
  _fix: makefile path issue in Windows OS_

* Merge pull request #10 from veto9292/feature/route-rule. 
  _add: proto packages & route_rule.proto file_

* Add: proto packages & route_rule.proto file. 

* Fix windows compile. 

* Improve ios  and windows. 

* Disallow delete active profile. 

* Better connection management, add bounce and show connection error. 

* Make easier access for quick setuo. 

* Refactor config options. 

* Update pods. 

* Update sentry. 

* Update. 

* Update sqlite3 dependency. 

* Update flutter. 

* Handle profile size. 

* Support correctly ios. 

* Update android libs. 

* Update packages. 

* Show error incase of fail. 

* Upgrade flutter. 

* Some refactor. 

* Refactor router. 

* Refactor: routes. 

* Update. 

* Merge branch 'ios' into new-design-v2. 

* Update dialog to platform dialog. 

* Merge remote-tracking branch 'origin/main' into ios. 

* Update. 

* Update. 

* Merge branch 'fix-latest' into new-design. 

* Update packages and fix web issues. 

* V3. 

* New UI design. 

* Merge remote-tracking branch 'origin/main' into ios-pv. 

* Add make with love in intro. 

* Improve ios UI and integrate it with os. 

* Update. 

* Update ios. 

* Remove 'needed_features' from free_configs. 

* Update free_configs. 

* Update cron schedule and add operations limit. 

* Modify stale.yml for cron schedule and messages. 
  _Updated the stale issue workflow to change the cron schedule and modify the stale issue message and timing._

* Update warp configuration with new server entries. 

* Update profile title in warp configuration. 

* Add new warp configurations and psiphon links. 

* Update title in free_configs for Warp profile. 

* Remove unused configurations for Insta-Youtube and Ainita. 
  _Removed several configurations related to Insta-Youtube and Ainita.net, including their titles, sublinks, tags, and consent messages._

* Change region from '-' to 'k' in free_configs. 
  _Updated region values from '-' to 'k' for two configurations._

* Add Mahsa profile configuration file. 

* Add Mahsa configuration profile to free_configs. 

* Update free_configs. 

* Update warp configuration with new detour format. 

* Update free_configs. 

* Update free_configs. 

* Create ainita. 

* Update free_configs. 

* Chore: update translations with Fink 🐦 

* Update super_fragment. 

* Update super_fragment. 

* Update super_fragment. 

* Update super_fragment. 

* Rename super_fragment.json to super_fragment. 

* Update super_fragment.json. 

* Create super_fragment.json. 

* Update free_configs. 

* Update free_configs. 

* Create free_configs. 

* Update fragment. 

* Update fragment. 

* Update fragment. 

* Create fragment. 

* Update bug_report.yaml. 

* Update bug_report.yaml. 

* Update bug_report.yaml. 

* Update bug_report.yaml. 

* Update bug_report.yaml. 

* Update bug_report.yaml. 

* Update bug_report.yaml. 

* Update bug_report.yaml. 

* Update bug_report.yaml. 

* Update bug_report.yaml. 

* Update README_ru.md. 

* Update README_cn.md. 

* Update README_br.md. 

* Update README_ja.md. 

* Update README_br.md. 

* Update README.md. 

* Update README_fa.md. 

* Update README_ru.md. 

* Update README_ja.md. 

* Update README_fa.md. 

* Update README_cn.md. 

* Update README_br.md. 

* Update README.md. 

* Merge pull request #1475 from simonkimi/main. 
  _Profile Tile InkWell Overflow Fix_

* Fix profile_tile clipBehavior. 

* Update README.md. 

* Merge pull request #1464 from kekomenos/patch-1. 
  _Update README.md_

* Update README.md. 
  _<!-- Copy-paste in your Readme.md file -->

<a href="https://next.ossinsight.io/widgets/official/analyze-repo-stars-history?repo_id=643504282" target="_blank" style="display: block" align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://next.ossinsight.io/widgets/official/analyze-repo-stars-history/thumbnail.png?repo_id=643504282&image_size=auto&color_scheme=dark" width="721" height="auto">
    <img alt="Star History of hiddify/hiddify-app" src="https://next.ossinsight.io/widgets/official/analyze-repo-stars-history/thumbnail.png?repo_id=643504282&image_size=auto&color_scheme=light" width="721" height="auto">
  </picture>
</a>

<!-- Made with [OSS Insight](https://ossinsight.io/) -->_

* Update README.md. 

* Create README.md. 

* Update README_ru.md. 

* Update README_cn.md. 

* Update README_ja.md. 

* Update README_br.md. 

* Update README_fa.md. 

* Update README.md. 

* Update README_br.md. 

* Update README_ja.md. 

* Update README_ru.md. 

* Update README_cn.md. 

* Update README_fa.md. 

* Update README_fa.md. 

* Update README.md. 

* Update README.md. 

* Merge pull request #1438 from proninyaroslav/linux-fix-silent. 
  _[Linux] Fix minimize to tray (silent start) option_

* [Linux] Fix minimize to tray if the option is enabled. 

* Update LICENSE.md. 

* Update CONTRIBUTING.md. 

* Update README.md. 

* Merge pull request #1403 from ldm0206/main. 
  _Update translations zh-CN_

* Chore: update translations with Fink 🐦 



## v2.5.7 (2024-10-03)

#### Other

* Merge pull request #1382 from TheLastFlame/main. 
  _Remembering window closing action_

* Feat: add action options for closing the application. 

* Chore: update .gitignore to exclude /data directory. 

* Refactor: replace HookConsumerWidget with ConsumerWidget and add ThemeModePrefTile. 



## v2.5.6 (2024-10-02)

#### Fix

* Version bug. 

* Version bug. 



## v2.5.5 (2024-09-29)

#### Other

* Merge pull request #1368 from tarzst/main. 
  _Update RU translations_

* Chore: update translations with Fink 🐦 



## v2.5.2 (2024-09-29)

#### Fix

* Typo. 



## v2.5.1 (2024-09-29)

#### Fix

* Exception. 

* Version. 



## v2.5.0 (2024-09-28)

#### Other

* Merge pull request #1335 from laperuz92/patch-1. 
  _Update russian translations_

* Update russian translations. 

* Merge pull request #1328 from yxiZo/main. 
  _Update translations_

* Chore: update translations with Fink 🐦 

* Merge pull request #1322 from andythesilly/main. 
  _set edgeToEdge ui mode_

* Chore: update translations with Fink 🐦 

* Set edgeToEdge ui mode. 



## v2.3.1 (2024-09-07)

#### Fix

* Android. 

#### Other

* Merge branch 'main' of https://github.com/hiddify/hiddify-next. 

* Change name to hiddifypackettunnel. 

* Fix android build issue. 



## v2.3.0 (2024-09-02)

#### New

* Add brazil region. 

#### Fix

* Black screenn when press back button. 

#### Other

* Hide back icon when no back. 

* Merge pull request #1277 from sillydillydiddy/main. 
  _Update translations_

* Chore: update translations with Fink 🐦 

* Merge pull request #1282 from vedantmgoyal9/patch-1. 
  _Update winget-releaser to latest_

* Update winget.yml. 

* Update winget.yml. 

* Update winget-releaser to latest. 

* Merge pull request #1278 from tensionc/main. 
  _fix: Black screenn when press back button_

* Merge remote-tracking branch 'origin/main' 

* Update warp. 

* Update warp. 

* Revert: Keep button, add judgment. 



## v2.2.0 (2024-08-21)

#### New

* Add several values for dns and url test in auto complete mode. 

* Add use xray core option. 

#### Changes

* Default tun mode to gvisor. 

#### Fix

* Bug. 

* Some hard coded items. 

* Apple bug. 

* Bug of back button in rtl flutter 3.24. 

* Naming of links containing &&detour. 

#### Other

* Better auto complete. 

* Remove hindi. 

* Update flutter to 3.24. 

* Merge pull request #1217 from lexxfin/main. 
  _chore: update translations with Fink 🐦_

* Chore: update translations with Fink 🐦 

* Merge pull request #1210 from bLueriVerLHR/main. 
  _Fix typo in stats_repository.dart_

* Fix typo in stats_repository.dart. 

* Chore: update translations with Fink 🐦 

* Include app configs before validaing proxies. 

* Chore: update translations with Fink 🐦 

* Change default warp mode to m4. 



## v2.1.5 (2024-08-05)

#### Fix

* Vpn service issue. 

#### Other

* Revert android changes. 

* Fix warp generation. 

* Try fix vpn. 

* Check macos. 

* Disable mac. 

* Revert changes to android vpn service. 

* Better tryicons. 



## v2.1.4 (2024-08-05)

#### New

* Add exit dialog when press close button. 

* Colorized tray icon. 

#### Fix

* Some bugs. 

* Bugs in tray icon. 

* Fr trnalsation. 

* Translate bug. 

* Single instance flutter in linux? 

#### Other

* Less retry for ipinfo. 

* Add french lang. 

* Test icon linux? 

* Connection button by proxy status indicator, change connected to connecting when timeout. 

* Formated export in json editor. 

* Merge pull request #1174 from Hannisiddiqui/main. 
  _Wanted to add hindi language for indian users_

* Inlang/manage: add languageTag hi. 

* Inlang/manage: install module. 

* Chore: update translations with Fink 🐦 

* Chore: update translations with Fink 🐦 

* Chore: update translations with Fink 🐦 

* Chore: update translations with Fink 🐦 

* Chore: update translations with Fink 🐦 

* Update warp. 

* Update release_message.md. 



## v2.1.1 (2024-08-02)

#### New

* Add turkey region. 

#### Other

* Add change log. 



## v2.1.0 (2024-08-02)

#### New

* Add invalid config label. 

#### Fix

* Error migrating from v3 to v4 database. 

* Url test issues, avoid multiple test, and change outbound on test. 

* Loop in android. 

#### Other

* Merge pull request #1162 from soyangelromero/main. 
  _Update translations EN - ES_

* Chore: update translations with Fink 🐦 

* Merge pull request #1154 from MR-TZ-dev/main. 
  _fix: error migrating from v3 to v4 database._

* Better get requests. 

* Fix; font. 



## v2.0.4 (2024-07-31)

#### New

* Add rich config editor. 



## v2.0.3 (2024-07-30)

#### Fix

* Bug. 



## v2.0.2 (2024-07-30)

#### Other

* Better editor. 



## v2.0.1 (2024-07-30)

#### Fix

* Ios build issue. 

* Ios bug. 

* Some bugs in configs and fix core bugs. 

* Editor text mode bug. 

#### Other

* Update. 

* Better json editor. 

* Test. 

* Use latest macos for build ios. 

* Test ios. 



## v2.0.0 (2024-07-30)

#### New

* Add json editor and editing configs <3. 

* Add custom url-test for each repository. 

#### Fix

* Link validator. 

* Provis? 

* Ios. 

#### Other

* Update warp. 

* Fix? 

* Ios? 

* Fix ios? 

* Fix bug. 



## v1.9.1 (2024-07-28)

#### New

* Add auto build for ios. 

* Add xray type. 

#### Fix

* Add warp issue. 

#### Other

* Revert to sdk 34. 

* Enable resolve-destination and ipv6 by default. 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Merge pull request #1108 from SonzaiEkkusu/main. 
  _Update Translations for Region Indonesia (id)_

* Update Translations for Region Indonesia (id) 

* Reset direct dns when region  change. 

* Update sdk to 35. 

* Better xray support. 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Merge pull request #1106 from amirsaam/main. 
  _General iOS Maintain_

* General iOS Maintain. 



## v1.9.0 (2024-07-25)

#### New

* Add10000 to all ports for prevenging permission error. add warp from github repository except for china. 

#### Fix

* Fixed problem not launching on Ubuntu 24.04 LTS. 

#### Other

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Merge pull request #1084 from MR-TZ-dev/fix/linuxLaunchFix. 
  _fix: fixed problem not launching on Ubuntu 24.04 LTS._

* Merge pull request #1092 from Metozak/main. 
  _Update translations_

* Chore: update translations with Fink 🐦 

* Merge pull request #1097 from SonzaiEkkusu/main. 
  _Add Indonesia region_

* Add Indonesia region. 

* Add core to 1.9.0. 

* Upgrade flutter. 

* Merge pull request #1073 from keyang556/main. 
  _Update translations_

* Chore: update translations with Fink 🐦 

* Update warp. 

* Update warp2. 

* Update warp2. 



## v1.7.0 (2024-07-17)

#### New

* Add more warp modes, handle both ipv4 and ipv6 in wireguard, add customizable size and more. 

#### Other

* Update warp2. 

* Create warp2. 

* Update warp. 



## v1.6.3 (2024-07-14)

#### Other

* Make pre-release by default. 



## v1.6.2 (2024-07-14)

#### Fix

* Qrcode issue and update qrcode lib. 

* Scanner. 

#### Other

* Renew warp configs on adding. 



## v1.6.1 (2024-07-14)

#### New

* Add knocker parameters. 

#### Fix

* Release issue. 

* Qrcode issue. 

#### Other

* Android. 

* Upgrade flutter. 

* Update flutter and make connection more smooth. 

* Show info dialog when reconnecting. 

* Merge pull request #1050 from itispey/dev-test. 
  _Reconnect automatically after changing service-mode_

* Reconnect automatically after changing service-mode. 

* Merge pull request #1053 from maxyxyd/main. 
  _Update translations_

* Chore: update translations with Fink 🐦 

* Chore: update translations with Fink 🐦 

* Chore: update translations with Fink 🐦 

* Chore: update translations with Fink 🐦 

* Merge pull request #1043 from nidghogg/main. 
  _Fixed camera permission handling for QR_

* Merge branch 'main' of https://github.com/nidghogg/hiddify-next. 

* Fixed Camera permission handling for QR. 



## v1.5.0 (2024-07-09)

#### Fix

* Test bug for geoassets. 

* Remove geoassets. 

#### Other

* Fix intro page buug. 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Merge pull request #1004 from Kianmehrgit/main. 
  _Update translations_

* Chore: update translations with Fink 🐦 

* Merge pull request #993 from fodhelper/fix-urltest-fails. 
  _Fix URLTest Fails_

* Update config_option_repository.dart. 

* Merge pull request #966 from SoranTabesh/main. 
  _Update translations_

* Chore: update translations with Fink 🐦 

* Merge pull request #965 from SoranTabesh/patch-1. 
  _Update locale_extensions.dart_

* Update locale_extensions.dart. 

* Merge pull request #988 from Amirali-Amirifar/fix-changelog-update-years. 
  _Fix CHANGELOG year_

* Fix CHANGELOG year. 
  _see diff._

* Merge pull request #934 from amirsaam/main. 
  _General iOS Maintaining_

* General iOS Maintaining. 

* Refactor. 

* Add basic routing options, auto update routing assets,use ruleset, remove geo assets. 



## v1.4.0 (2024-06-02)

#### Fix

* Naming bug. 

* Bug. 

* Bug. 

* Ios. 

* Lang. 

* Bug. 

* Make dark tray icon windows-only. 

#### Other

* Merge pull request #817 from felixhaeberle/main. 
  _Update translations_

* Merge branch 'main' into main. 

* Chore: update translations with Fink 🐦 

* Chore: update translations with Fink 🐦 

* Merge pull request #811 from amirsaam/main. 
  _New Bundle + Pods + PrivacyAPIs_

* Privacy Targets. 

* Privacy Declaration. 

* New Bundle + Pods. 

* Merge branch 'android-fix-action-bug' 

* Downgrade flutter. 

* Master. 

* Downgrade to 3.22.0. 

* Upgrade flutter. 

* Update to flutter 3.21. 

* Update. 

* Downgrade flutter. 

* Temporary disbale apk build. 

* Update. 

* Update. 

* Test. 

* Update. 

* Update. 

* Upgrade gradle version. 

* Tmp test. 

* Add more log. 

* Update flutter action. 

* Add debug and ios. 

* Fix lang update. 

* Merge pull request #778 from Pikman/main. 
  _Update translations_

* Merge branch 'main' into main. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Merge pull request #894 from xmha97/main. 
  _Capitalize the installation folder_

* Update make_config.yaml. 

* Merge pull request #902 from MrIbrahem/main. 
  _Update ar translations_

* Chore: update translations with Fink 🐦 

* Merge pull request #4 from MrIbrahem/patch-1. 
  _Patch 1_

* Update strings_ar.i18n.json. 

* Update strings_ar.i18n.json. 

* Update strings_ar.i18n.json. 

* Update strings_ar.i18n.json. 

* Update make_config.yaml. 

* Update settings.json. 

* Update locale_extensions.dart. 

* Merge pull request #3 from MrIbrahem/patch-1. 
  _Update strings_ar.i18n.json_

* Update strings_ar.i18n.json. 

* Update strings_ar.i18n.json. 

* Merge pull request #2 from MrIbrahem/patch-1. 
  _Create strings_ar.i18n.json_

* Create strings_ar.i18n.json. 

* Merge pull request #814 from keyang556/main. 
  _Update Traditional Chinese translations_

* Chore: update translations with Fink 🐦 

* Chore: update translations with Fink 🐦 

* Chore: update translations with Fink 🐦 

* Add warp config, update to flutter 1.22. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Merge pull request #770 from alkstsgv/main. 
  _Update translations_

* Fink 🐦: update translations. 

* Test. 

* Merge pull request #751 from sky96111/main. 
  _fix: make auto dark tray icon windows-only_

* Merge pull request #737 from SoranTabesh/main. 
  _Update translations_

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Rename strings_ckb-KU.i18n.json to strings_ckb-KUR.i18n.json. 

* Update settings.json. 

* Fink 🐦: update translations. 

* Update README_br.md. 

* Update README_ja.md. 

* Update README_ru.md. 

* Update README_cn.md. 

* Update README_fa.md. 

* Update README.md. 

* Update core. 

* Merge pull request #726 from HSSkyBoy/main. 
  _inlang: update zh-TW transition_

* Update zh-TW transition. 

* Merge pull request #705 from iamgiko/main. 
  _Update translations_

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 

* Update LICENSE.md. 

* Update LICENSE.md. 

* Update README_ru.md. 

* Update README_ja.md. 

* Update README_cn.md. 

* Update README_ja.md. 

* Update README_br.md. 

* Update README_fa.md. 

* Update README.md. 

* Merge pull request #698 from betaxab/p1. 
  _inlang: update translations_

* Inlang: update translations. 



## v1.1.1 (2024-03-20)

#### New

* Add tproxy. 

#### Fix

* Gvisor. 

* Issue. 

#### Other

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Merge pull request #696 from HSSkyBoy/main. 
  _Update translations (zh_TW and zh_CN)_

* 更新 strings_zh-TW.i18n.json. 

* 更新 strings_zh-TW.i18n.json. 

* Update strings_zh-TW.i18n.json. 

* 更新 strings_zh-TW.i18n.json. 

* Change APP name. 

* 更新 strings_zh-TW.i18n.json. 

* 更新 strings_zh-CN.i18n.json. 

* Bump version. 

* Merge pull request #692 from sky96111/main. 
  _Update translations_

* Fink 🐦: update translations. 

* Merge pull request #686 from sky96111/main. 
  _feat: Use dark tray icon in light theme_

* Feat: dark tray icon in light theme. 

* Merge pull request #690 from imshahab/m3-dynamic-theme. 
  _Implement Material 3 dynamic theming_

* Implement Material 3 dynamic theming. 

* Merge pull request #685 from Nyar233/main. 
  _Update translations_

* Fink 🐦: update translations. 

* Merge pull request #682 from alirezafarvardin/main. 
  _Update translation (Persian)_

* Merge branch 'main' into main. 

* Update bug_report.yaml. 

* Update bug_report.yaml. 

* Update bug_report.yaml. 

* Update bug_report.yaml. 

* Update bug_report.yaml. 

* Update bug_report.yaml. 

* Fink 🐦: update translations. 

* Fink 🐦: update translations. 



## v1.0.0 (2024-03-18)

#### New

* Add review. 

#### Fix

* Isssue with singbox 1.8.9. 

* Ios. 

* Implementation. 

* Test, update to singbox 1.8.9. 

* Bug in warp config. 

#### Other

* Update release_message.md. 

* Update README.md. 

* Update README_br.md. 

* Update README_ja.md. 

* Update README_cn.md. 

* Update README_ru.md. 

* Update README_ru.md. 

* Update README_fa.md. 

* Update README_ru.md. 

* Update README_ru.md. 

* Update README_cn.md. 

* Update README_ja.md. 

* Update README_br.md. 

* Update README.md. 

* Update release_message.md. 

* Update README.md. 

* Fix postServiceClose implementation. 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Fink 🐦: update translations. 

* Remove mux. 

* Merge branch 'pr/alikhabazian/668-1' 

* Resolve qr code permssion issue. 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Merge pull request #668 from alikhabazian/newyear. 
  _add image field to ConnectionButton_

* Add useImage feild for change image in every newyear and increase quality. 

* Add image field to ConnectionButton. 

* Update. 

* Merge pull request #653 from alirezafarvardin/main. 
  _Update translations_

* Inlang/manage: add languageTag zh-TW. 

* Inlang/manage: add languageTag zh-CN. 

* Inlang/manage: add languageTag tr. 

* Inlang/manage: add languageTag ru. 

* Inlang/manage: add languageTag pt-BR. 

* Inlang/manage: add languageTag id. 

* Inlang/manage: add languageTag es. 

* Inlang/manage: remove languageTag es. 

* Inlang/manage: add languageTag es. 

* Inlang/manage: remove languageTag zh-CN. 

* Inlang/manage: remove languageTag id. 

* Inlang/manage: remove languageTag ru. 

* Inlang/manage: remove languageTag tr. 

* Inlang/manage: remove languageTag es. 

* Inlang/manage: remove languageTag zh-TW. 

* Inlang/manage: remove languageTag pt-BR. 

* Merge branch 'hiddify:main' into main. 

* Fink 🐦: update translations. 

* Test flight only release. 

* Add core grpc server. 



## v0.17.12 (2024-03-14)

#### New

* Refactor testflight. 

* Add installation dependencies for apple. 

* Add ios build process. 

* Add Indonesian language. 

* Add hiddifycli and resolve all false positve from anti virus, auto exit during installation. 

* Add support for flag emoji in proxy names. 

* Add version draft. 

* Auto replace signed exec. 

* Update to singboc 1.8.7. 

* Enable tunnel service again, add signing, msix, more log less info. 

* Add ipwho.is. 

* Use timezone for location detector. 

* Add warp fake packet delay, add warp detour, add new ipinfo api. 

#### Fix

* Apple release. 

* Bug. 

* No commit message. 

* Release to ios. 

* Ios publishing. 

* Var. 

* Var. 

* Vaiable issue. 

* Potential fix to issue in some windows? 

* Msix package. 

* Signing. 

* Version. 

* Pub get issue? 

* Build. 

* Flag. 

* Ip flag. 

* Bug in versioned draft. 

* Invalid version string for draft. 

* Action bugs. 

* Signing. 

* Signing. 

* Cert? 

* Generate Warp Config on iOS. 
  _+ pod install new packages_

* Msix issue. 

* Appimage fixed. issue: #513. 

* Name. 

* Intro page bug and fakepacket delay bug. 

* Exception reporting on failing in getting ip. 

* Exception when there is no active profile. 

* Ip info. 

* Build bug. 

* Translation bug, disable signing for pull req. 

* Bug in change interface listener. 

* Update download paths in release page. 

* Logo, add name for hiddify warp sub. 

#### Other

* Update. 

* Update. 

* Update. 

* Update. 

* Update. 

* Disable: permission handler for windows. 

* Disable redundent action run for release. 

* Merge pull request #647 from hiddify/ios. 
  _Ios_

* Upload versioned. 

* Update. 

* Update. 

* Update ios release. 

* Upload to appstore in macos. 

* Test testflight upload. 

* Fix name issue. 

* Update. 

* Update. 

* Update. 

* Add provisioning profiles. 

* Add SingBoxPacketTunnel. 

* Update. 

* Update. 

* Add prereq of ios. 

* Allow ci build from all branches. 

* Revert changes for test. 

* Test disabling system tray. 

* A test for possible bug in some windows. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Update signing. 

* Downgrade flutter action. 

* Merge pull request #621 from hei-hilman/main. 
  _add new translation (Indonesian)_

* Add indonesian translation. 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Fix qr code scanner. 

* Change translation keys. 

* Change experimental feature notice. 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Change sidebar stats. 

* Add emoji font for flags. 

* Use software rendering for windows. may resolve white screen? 

* Update README_br.md. 

* Update README_ja.md. 

* Update README_ru.md. 

* Update README_cn.md. 

* Refactor config options. 

* Merge branch 'be1c1bb580ec039044e8057ae1469153008cdb4d' 

* Add reconnect and animations to connection button. 

* Add quick settings. 

* Update release_message.md. 

* Bump Flutter (v3.19) and dependencies. 

* Remove redundant logs. 

* Change db initialization. 

* Remove draft version. 

* Make it universal for all os. 

* Add versioned draft. 

* Simple debug to bug of some windows. 

* Update README_fa.md. 

* Update README.md. 

* Update README.md. 

* Update README.md. 

* Update README.md. 

* Update README.md. 

* Update README.md. 

* Add Config options import. 

* Disable signing. 

* Add hide icon from dock on mac. 

* Add reconnect alert for config options. 

* Refactor preferences. 

* Merge pull request #585 from amirsaam/main. 

* Update msix. 

* Merge pull request #577 from Aryangh1379/Hiddify-develop. 

* Merge pull request #572 from Aryangh1379/Hiddify-develop. 
  _Hiddify develop_

* Forgot to remove -x from !#/bin/bash :) 

* Add AppRun parameters - provided a help menu. 

* Temporary disable windows service. 

* Update README.md. 

* Update README_ru.md. 

* Update README_cn.md. 

* Update README_cn.md. 

* Update README_cn.md. 

* Update README_ru.md. 

* Update README_ru.md. 

* Update README_ja.md. 

* Update README_fa.md. 

* Update README_br.md. 

* Merge pull request #532 from mascenaa/main. 
  _Add README in Portuguese_

* Adding a README in Portuguese. 

* Merge pull request #556 from Aryangh1379/Hiddify-develop. 
  _AppRun file error fixed. AppImage now is usable_

* AppRun file error fixed. AppImage now is usable. 

* Merge pull request #549 from pierrot-p/main. 
  _[PT-BR]  inlang: Added missing translations_

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Merge pull request #546 from nya-main/main. 
  _update translations(CN)_

* Manually repair an entry. 

* Inlang: update translations. 

* Merge pull request #547 from amirsaam/main. 
  _macOS AppIcon_

* MacOS AppIcon. 

* Add timezone based region detection. 

* Url test is only valid for group not a single proxy. 

* Potentioal fix for crash in some windows. 

* Bump libcore. 

* Excluding aab from building draft. 

* Remove aab draft build. 

* Change warp options. 

* Fix Portuguese locale. 

* Add build test. 

* Update dependencies. 

* Change ip error. 

* Remove extra warp configs. 

* Update README_ru.md. 

* Merge pull request #509 from nevazno00/patch-1. 
  _Update README_ru.md_

* Update README_ru.md. 

* Merge pull request #527 from mascenaa/main. 
  _Add a PT-BR Translate file._

* Add a PT-BR Translate file. 

* Merge pull request #508 from kouhe3/zh-cn-i18n-patch-2. 
  _strings_zh-CN.i18n.json_

* Merge branch 'main' into zh-cn-i18n-patch-2. 

* Merge pull request #523 from nya-main/main. 
  _Update translations_

* Merge branch 'main' into main. 

* Merge pull request #528 from KintaMiao/main. 
  _Update translations_

* Inlang: update translations. 

* Inlang: update translations. 

* Fix build. 

* Add more haptic feedback. 

* Zh-cn translate. 

* Detailed subscription info. 

* Add detailed subscription info. 

* Fix test. 

* Add ci test. 

* Add warp config generator. 

* Update changelog. 

* Change ip refresh. 

* Add auto ip check option. 

* Change ip error refresh button. 

* Change mapping. 

* Fix issue in installing packages in ubuntu. 

* Fix connection on desktop. 

* Change interval mapping. 

* Fix chinese locale. 

* Add haptic feedback. 

* Format zh-CN.i18n.json And remove duplicate. 

* Merge pull request #410 from junlin03/main. 
  _更新繁體中文翻譯_

* Merge branch 'main' into main. 

* Merge pull request #482 from guoard/fix/downlaod_path. 
  _fix: update download paths in release page_

* Merge pull request #481 from amirsaam/main. 
  _Bugs in config_option_entity.dart_

* Update config_option_entity.dart. 

* Bugs in config_option_entity.dart. 

* Change mapping and bug fixes. 

* Change icons. 

* Improve ping indicator. 

* Change service mode choices. 

* Fix ip widget directionality. 

* Merge branch 'main' into main. 

* Inlang: update translations. 



## v0.15.8 (2024-02-14)

#### New

* Update icon. 

* Add seperated VPN service mode. 

* Add some example of new warp configs. 

* Update active profile and its ping, 

* Change app icon to stable. 

* Add unavailble mark, fix: windows release bug. 

#### Changes

* Change name to Hiddify. 

#### Fix

* Appimage tunnel service bug. 

#### Other

* Change ip obscure. 

* Improve accessibility. 

* Change service error handling. 

* Fix connection info. 

* Fix widget build conflict. 

* Revert build image for appimage to 22.04. 

* Update README_cn.md. 

* Update README.md. 

* Update README.md. 

* Update README_ja.md. 

* Update README_fa.md. 

* Update README_ru.md. 

* Update README_ru.md. 

* Update README_cn.md. 

* Update README_cn.md. 

* Update README_ja.md. 

* Update README_fa.md. 

* Update README.md. 

* Merge pull request #454 from amirsaam/main. 
  _Update iOS Icons_

* AppIcon Update. 

* Update iOS Icons. 

* Add proxy http adapter. 

* Fix android service mode. 

* Merge pull request #453 from amirsaam/main. 
  _Update Makefile_

* Update Makefile. 

* Change routing setup. 

* Fix connection info ui. 

* Make ip private for both footer and sidebar. 

* Make ip anonymous. 

* Add syncthing ignore files. 

* Add desktop active proxy info. 

* Add active proxy delay indicator. 

* Fix commands. 

* Change translation fallback strategy. 

* Update CONTRIBUTING.md. 

* Merge pull request #439 from amirsaam/main. 
  _Fix iOS Logger_

* Fix iOS Logger. 



## v0.15.6 (2024-02-09)

#### New

* Add macos pkg file and remove zip wrapper. 

* Add custom AppRun: need forked distributor. 

* Add intro based on user lang and region. 

* Hide hidden nodes. 

* Move running admin service to core. 

* Display go errors. 

* Add tunnel service for windows and linux. 

* Show groups always on top. 

* Change update time when selected. 

* Make activated profile always in top. 

* Add postfix to name if it is not unique. 

* Add link parser and allow custom configs to be imported. 

#### Changes

* Use our flutter distrobutor version and downgrade windows version (possible fix of build error) 

#### Fix

* Unix copy bug. 

* Build linux. 

* Dynamic varible in github action. 

* Windows? 

* Windows build? 

* Typo. 

* Windows build. 

* Appimage build and add make req for linux. 

* Service location bug in linux. 

* Update of protocol handler. 

* Bug in logging go erros. 

* Check core before release. 

#### Other

* Refactor  build. 

* Add debug build for windows. 

* Rerun windows without cache. 

* Add ios connection info. 

* Fix ui inconsistency. 

* Fix local build commands. 

* Fix android bugs. 

* Add connection info footer. 

* Add ip info fetcher. 

* Merge pull request #416 from EbrahimTahernejad/patch-1. 
  _Make logger global_

* Use shared instance of logs to log. 

* Added shared instance for LogsEventHandler. 

* Merge pull request #414 from amirsaam/main. 
  _Log for iOS by @ Akuma_

* Log for iOS by @ Akuma. 

* Add ios command client. 

* Change make flags. 

* Change the name of tunnel service to HiddifyService. 

* Make makefile cross platform. 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Add cloudflare warp options. 

* Temporary disable app image build. 

* Change again to ubuntu 22.04. 

* Update ci.yml. 

* Disable tunnel service for mac. 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Remove unnecessary dependencies. 

* Fix mobile routing behavior. 

* Bump java version. 

* Update dependencies. 

* Fix intro page margin. 

* Send panic to sentry. 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Merge pull request #371 from eltociear/add_ja-readme. 
  _Add Japanese README_

* Add Japanese README. 

* Merge pull request #389 from leic4u/patch-1. 
  _Update README_cn.md_

* Update README_cn.md. 

* Update README.md. 

* Add mux to experiments && update translations. 



## v0.15.4 (2024-01-26)

#### Fix

* Fragment bug. 



## v0.15.3 (2024-01-26)

#### New

* Add warp option (experimental) 

#### Fix

* Typo. 

#### Other

* Bump to singbox 1.8.4, and fix bugs. 

* Refactor makefile. 

* Update Hiddify Packages. 

* Update README_ru.md. 

* Update README_cn.md. 

* Update README_fa.md. 

* Update README.md. 

* Update README_fa.md. 

* Update to core 0.12.1, singbox 1.8.2. 

* Update build.yml. 

* Make 1.1.1.1 as default dns server. 

* Speed up ping. 

* Update libcore. 



## v0.14.20 (2024-01-21)

#### Other

* Update feature_request.yaml. 

* Update bug_report.yaml. 



## v0.14.11 (2024-01-20)

#### New

* Add deb and rpm build. 

#### Fix

* Versioning issue in ios singbox platform extension. 

* Release bug. 

* Release bug. 

* Build linux. 

* Stats bug in iOS. 

* Some bugs in ios. 

#### Other

* Merge pull request #351 from amirsaam/main. 
  _use universal bundleid from base.xconfig_

* Use universal bundleid from base.xconfig. 

* Merge pull request #350 from amirsaam/main. 
  _ios log handler base functionality_

* Log handler base functionality. 
  _+ fix makefile ios-temp-prepare upgrading pub
+ remove tvOS from libcore local spm
+_

* Add mux options. 

* Add mux. 

* Update release_message.md. 

* Update build.yml. 

* Update changelog. 

* Update readme. 

* Fix ios stats. 

* Add reset tunnel option on ios. 

* Update build.yml. 

* Fix release. 

* Fix release. 

* FIX: RELEASE BUG. 

* Fix release bug in macos. 

* Update build.yml. 

* Update build.yml. 

* Update build.yml. 

* Update dependencies. 

* Fix not releasing linux packages. 

* Merge pull request #347 from amirsaam/main. 
  _fix connection bug after bundle update_

* Fix connection bug after bundle update. 

* Merge pull request #345 from amirsaam/main. 
  _update to latest itunes connect_

* Update to latest itunes connect. 

* Revert changes for swift package. 

* Merge pull request #344 from amirsaam/main. 
  _switch to local spm to load libcore_

* Merge branch 'main' of https://github.com/amirsaam/hiddify-next. 

* Merge branch 'hiddify:main' into main. 

* Remove tvOS in singbox target. 

* Remove tvOS, previously added apple vision for ipad. 

* Handle xcode crash. 

* Switch to local spm. 

* Fix make ios. 

* Bumpcore version to v0.11. 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Merge pull request #343 from amirsaam/main. 
  _url scheme +  target dependency + general update_

* Merge branch 'hiddify:main' into main. 

* Add url scheme. 

* Update Package.resolved. 

* Target dependancy + pod update, package resolve. 

* Remove hiddify://import/ from export option. 

* Merge pull request #342 from amirsaam/main. 
  _getting libcore from spm, adding landscape mode_

* Merge branch 'main' of https://github.com/amirsaam/hiddify-next. 

* Delete pubspec.lock. 

* Revert some changers. 
  _This reverts some of commit dde7c2419a12e0f36976f4c0ff8e66d882ec62ac._

* Update pod, getting libcore from spm, adding landscape mode. 

* Change profile options modal. 

* Fix infinite sub expire date (#334) 
  _* Fix infinite sub expire date

* fix expire

* fix build

* refactor

* make it better readable

* Fix infinite sub

* Add test for infinite sub

---------_

* Fix fragment bugs. 

* Merge pull request #340 from amirsaam/main. 
  _fix ui not showing connected after relaunch_

* Fix ui not showing connected after relaunch. 

* Merge pull request #338 from amirsaam/main. 
  _add push notification entitlement_

* Merge branch 'main' of https://github.com/amirsaam/hiddify-next. 

* Add config export on ios. 

* Fix ios connection status on app restart. 

* Add push notification entitlement. 

* Fix attempt. 

* Fix. 

* Fix ci again. 

* Fix ci tag matching. 

* Fix ci. 

* Change logger to print in console. 

* Change routing assets order. 

* Change options description. 

* Fix ci tag pattern. 

* Fix ci. 

* Change workflows. 

* Add missing es translations. 

* Inlang: update translations. 

* Fix infinite sub traffic. 

* Fix bugs. 

* Fix modal text alignment. 

* Merge pull request #329 from amirsaam/newMain. 
  _revert landscape mode_

* Revert landscape mode. 

* Merge pull request #328 from amirsaam/main. 
  _remove unnecessary force unwrap, libcore linking add landscape mode_

* Remove unnecessary force unwrap, libcore linking add landscape mode, 

* Change ios method error handling. 

* Fix bugs. 

* Remove custom_lint. 

* Add vscode launch config macos designed for ipad. 

* Fix ios flutter plugins. 

* Fix ios core name. 

* Merge pull request #323 from amirsaam/main. 
  _better fix for vpn connecting_

* Better fix for vpn connecting. 

* Merge pull request #321 from amirsaam/main. 
  _match exportOptions identifiers with project_

* Fixing not connecting to vpn. 

* Match exportOptions identifiers with project. 

* Merge pull request #319 from amirsaam/main. 
  _fix vpn profile not being created + changing run to release_

* Fix vpn profile not being created + changing run to release. 

* Merge pull request #318 from amirsaam/main. 
  _ios fix?_

* Ios fix? 

* Fix build. 

* Fix windows deep link. 

* Merge pull request #316 from amirsaam/main. 
  _Update pubspec.lock_

* Update pubspec.lock. 

* Merge pull request #315 from amirsaam/main. 
  _add back cupertino_http_

* Add back cupertino_http. 

* Update. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-next. 

* Update appcast. 



## v0.13.6 (2024-01-07)

#### Other

* Fix build. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-next. 

* Fix qr scanner links. 

* Update changelog. 

* Update core (sing-box v1.7.8) 

* Update dependencies. 

* Remove unused dependencies. 

* Refactor service wrappers. 

* Update. 

* Update ios. 

* Change default connection test url. 

* Fix android service mode switch. 

* Add profile fetch cancel. 

* Add update all subscriptions. 

* Fix profile update service. 

* Inlang: update translations. 

* Change app http client. 

* Inlang: update translations. 

* Fix bugs. 

* Add experimental flag to new config options. 

* Add connection from lan option. 

* Add dns routing option. 

* Add bypass lan option. 

* Fix profile edit with new url. 

* Change tls tricks settings section name. 

* Fix db migration bug. 

* Bump version. 

* Fix minor bugs. 

* Remove desktop auto connect. 

* Add experimental feature notice. 

* Update README.md. 

* Update README.md. 

* Fix multi instance on windows. 

* Inlang: update translations. 

* Inlang: update translations. 

* Update README_cn.md. 

* Update README_cn.md. 
  _Some proxy software such as clash do not have official Chinese names and use English by default._

* Add experimental flag in settings ui. 

* Fix inlang setup. 

* Remove robocopy. 

* Fix build. 

* Fix windows portable again. 

* Update changelog. 

* Add android high refresh rate support. 

* Refactor desktop window management and tray. 

* Fix macOS restore from dock. 

* Add desktop shortcuts. 



## v0.12.3 (2023-12-28)

#### Changes

* Fix inconsistent channel naming. 

#### Fix

* Set codec for stream handlers. 

* Ios launch bug. 

#### Other

* Add Afghanistan region. 

* Fix packaging bug. 

* Fix windows packaging. 

* Fix bugs. 

* Change minimum macos version in docs. 

* Add version to desktop window. 

* [fix]: SettingsPickerDialog pop exception. 

* Update ios. 

* Ios: add /platform event channel. 

* Feat: Added stats stream for ios. 

* Feat: Added stats stream for ios. 

* Update ios. 

* Update ios. 

* Update ios. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-next. 

* Ios update. 



## v0.12.2 (2023-12-23)

#### Other

* Remove native http client (temporarily) 

* Update dependencies. 

* Update core (sing-box v1.7.6) 

* Fix bugs. 

* Update core (sing-box v1.7.5) 

* Change initialization and logging. 



## v0.12.1 (2023-12-21)

#### Other

* Fix preferences initialization error. 

* Bump android sdk version. 

* Fix android service mode. 

* Change privacy policy url. 

* Update appcast. 



## v0.12.0 (2023-12-20)

#### New

* Add support for hysteria and wg. 

* Add user-agent like clash sing-box for better compatibility. 

* Send all releases to beta by default. 

#### Fix

* Bug in  windows portable. 

* Linux parse. 

#### Other

* Add hiddify/iimport schema. 

* Fix chinese inlang url. 

* Update README_ru.md. 

* Update README_cn.md. 

* Update README.md. 

* Update README.md. 

* Update README_ru.md. 

* Update README_cn.md. 

* Update README.md. 

* Update README_fa.md. 

* Update README_fa.md. 

* Update README_fa.md. 

* Update README.md. 

* Update changelog. 

* Change memory limit on desktop. 

* Remove locale name provider. 

* Fix service mode. 

* Add android dynamic notification. 

* Add android stats channel. 

* Fix translation generator. 

* Add config option reset. 

* Add missing routing asset warning. 

* Fix text input traversal. 

* Add basic d-pad support. 

* Fix tray initialization bug. 

* Update LICENSE.md. 

* Update LICENSE.md. 

* Update LICENSE.md. 

* Update README_fa.md. 

* Update README_fa.md. 

* Update README_cn.md. 

* Update README_ru.md. 

* Update README.md. 

* Add preferences migration. 

* Fix tray behavior. 

* Fix intro routing bug. 

* Fix macos build. 

* Fix macos name. 

* Fix macos icon. 

* Update README.md. 

* Update README.md. 

* Update README.md. 

* Update ios. 

* Update ios. 

* Update ios. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-next. 

* Fix build. 

* Change entrypoint. 

* Add TLS trick config options. 

* Update ios. 

* Update platform interface. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-next. 

* Update dev-i.yml. 

* Update dev-i.yml. 

* Update pubspec.yaml. 

* Create dev-i.yml. 

* Update changelog. 

* Update dependencies. 

* Update core (singbox v1.7) 

* Fix status mapper. 

* Refactor. 

* Refactor logs. 

* Remove unused clash api. 

* Update core (singbox 1.7.0-rc.2) 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Refactor router. 

* Refactor profiles. 

* Update changelog. 

* Fix chinese typography bug. 

* Add soffchen geo assets. 

* Refactor geo assets. 

* Update dependencies. 

* Bump ci sdk version. 

* Bump sdk version. 

* Update README.md. 

* Update README_fa.md. 

* Update README_cn.md. 

* Update README_ru.md. 

* Update README_ru.md. 

* Update README.md. 

* Update README.md. 

* Update release_message.md. 

* Update appcast. 

* Merge pull request #189 from jomertix/main. 
  _Update ru strings_

* Nothing changed strings_tr.i18n.json. 

* Nothing changed strings_fa.i18n.json. 

* Inlang: update translations. 

* Inlang: update translations. 

* Update. 



## v0.11.1 (2023-11-19)

#### Other

* Fix android manifest. 

* Fix documentation. 

* Update release_message.md. 



## v0.11.0 (2023-11-19)

#### New

* Add ic_launcher for android tv. 

* Publish dev release to seperate channel. 

* Add winget. 

* Add prepare to make file. 

#### Fix

* Build-linux-libs. 

* Build. 

* Naming issue. 

* Winget release. 

* Action version. 

* Winget publish. 

* Build error. 

* No commit message. 

* Build. 

* Bug. 

* Build. 

* Distutils. 

* No commit message. 

#### Other

* Change default direct dns. 

* Revert "new: add ic_launcher for android tv" 
  _This reverts commit 49bb62c8289d0885a762e01b7f0785690a7d3af7._

* Change ir region rules. 

* Merge pull request #179 from betaxab/main. 
  _Update translations_

* Inlang: update translations. 

* Add recommended geo assets. 

* Add error handling for geo assets. 

* Fix build. 

* Add geo assets settings. 

* Fix bug in strings_tr.i18n.json. 

* Merge pull request #173 from hasankarli/main. 
  _Update Turkish translations_

* Inlang: update translations. 

* Merge pull request #169 from solokot/main. 
  _Update Russian translation_

* Merge branch 'main' into main. 

* Merge pull request #168 from jomertix/main. 
  _inlang: update translations_

* Inlang: update translations. 

* Merge pull request #172 from Locas56227/main. 
  _Fix and improve Chinese README_

* Fix and improve Chinese README. 

* Update build.yml. 

* Update appcast. 

* Add navigation to system tray. 

* Update Russian translation. 
  _and partially revert ugly inlang changes_

* Change http adapter. 

* Add independent dns cache option. 

* Fix bottom navigation bar accessibility. 

* Update README_ru.md. 

* Update README_cn.md. 

* Update README_fa.md. 

* Update README.md. 

* Update release_message.md. 

* Update README_ru.md. 

* Update README_cn.md. 

* Update README_fa.md. 

* Update README.md. 

* Merge pull request #165 from huajizhige/main. 
  _Improve translation_

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Update appcast. 

* Fix release command. 

* Add subscription qr code share. 

* Improve qr code scanner ux. 

* Fix code typo. 

* Ci: ignore appcast. 

* Merge pull request #164 from jomertix/main. 
  _Update ru string_

* Update strings_ru.i18n.json. 
  _Fix translation_

* Update strings_ru.i18n.json. 
  _Fix translate_

* Merge pull request #162 from solokot/main. 
  _Update strings_ru_

* Update strings_ru. 
  _Fix google translate_

* Merge pull request #161 from Aloxaf/Aloxaf-patch-1. 
  _fix: build-linux-libs_

* Add sub link share. 

* Fix bootstrap bug. 

* Add proxy tag dialog. 

* Add export config to clipboard. 

* Add geoassessts to makefile prepare. 

* Merge pull request #155 from solokot/main. 
  _Update strings_ru_

* Update strings_ru. 

* Add service mode and strict route. 

* Add basic privilege check. 

* Fix ui bugs. 

* Remove unnecessary preferences. 

* Fix config preferences. 

* Update changelog. 

* Update core to v0.8.0. 

* Fix manual update checker. 

* Fix logs page scroll. 

* Fix android service restart. 

* Fix android service revoke. 

* Change toast. 

* Fix linting and cleanup. 

* Remove execute config as is. 

* Update dependencies. 

* Update README_cn.md. 

* Update README_cn.md. 

* Update README_ru.md. 

* Update README_cn.md. 

* Update README_fa.md. 

* Update README.md. 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Merge pull request #138 from huajizhige/main. 
  _inlang: update translations_

* Inlang: update translations. 

* Update. 

* Fix. 

* Fix. 

* Test. 

* Merge pull request #137 from huajizhige/patch-1. 
  _Update README_cn.md_

* Update README_cn.md. 
  _Improve translation_

* Update README_cn.md. 

* Update README_cn.md. 

* Update README_ru.md. 

* Update README_cn.md. 

* Update README_ru.md. 

* Update README_fa.md. 

* Update README.md. 

* Update README.md. 

* Fix. 

* Update. 

* Fix. 

* Fix build. 

* Add distutils. 

* Improve Android TV. 

* Update. 

* Add. 

* Fix appcast url. 

* Add appcast. 

* Add auto connect on start. 

* Merge pull request #123 from Nyar233/main. 
  _Update translations_

* Inlang: update translations. 

* Update release_message.md. 

* Update release_message.md. 

* Merge pull request #115 from solokot/main. 
  _Update Russian: fix google translate_

* Update Russian: fix google translate. 

* Merge pull request #113 from Nyar233/main. 
  _inlang: update translations_

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Inlang: update translations. 

* Change system tray options. 

* Add core mode. 

* Add sidebar stats for large screens. 

* Update dependencies. 

* Change router for different screen size. 

* Merge pull request #108 from Hiiirad/patch-1. 
  _Update auto_translator.py to fix the Path Traversal Vulnerability_

* Update auto_translator.py to fix the Path Traversal Vulnerability. 



## v0.10.0 (2023-10-27)

#### New

* Add ios core library to the project. 

#### Fix

* Ipa. 

#### Other

* Remove reconnect on auto profile update. 

* Update changelog. 

* Add selected tag for selector outbounds. 

* Add core debug flag. 

* Add url test delay color. 

* Change info logs. 

* Delete .github/help/linux/آموزش هیدیفای‌نکست فارسی لینوکس.desktop. 

* Delete .github/help/mac-windows/آموزش هیدیفای‌نکست فارسی.url. 

* Update dependencies. 

* Change pre release update checking off. 

* Add terms and privacy to about page. 

* Add memory limit option. 

* Change directory management. 

* Comment ios. 

* Change app id. 

* Merge pull request #98 from GFWFighter/main. 
  _Initial iOS version_

* Merge pull request #1 from GFWFighter/ios. 
  _iOS_

* Merge branch 'main' into ios. 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Merge pull request #95 from solokot/main. 
  _Update Russian_

* Update Russian. 
  _Mainly fix google translate of  new worlds_

* Change logging. 

* Change changelog workflow. 

* Add russia region. 

* Change theme prefs. 

* Merge pull request #90 from solokot/main. 
  _Russian translation: fix some mistakes_

* Russian translation: fix some mistakes. 

* Update README.md. 

* Update README.md. 

* Update README.md. 

* Update README.md. 

* Update README.md. 

* Add rules. 

* Update LICENSE.md. 

* Inlang: update translations. 

* Merge pull request #85 from leic4u/main. 
  _Update README_cn.md_

* Update README_cn.md. 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Add inlang translations. 

* Add inlang project and remove localize. 

* Merge pull request #82 from Iam54r1n4/main. 
  _add inlang translator_

* Update: fr_FR.json. 

* Add: french language. 

* Add: inlang translation files(incomplete) 

* Add: setup inlang translation. 

* Merge pull request #74 from lifeindarkside/patch-1. 
  _Update strings_ru.i18n.json_

* Update strings_ru.i18n.json. 
  _Update some wrong interpretation_

* Update README_ru.md. 

* Update README_cn.md. 

* Update README.md. 

* First working version. 

* Underlying VPN Logic. 

* Initialize Packet Tunnel + Config. 

* Update Tutorial_For_HiddifyNext_Linux.desktop. 

* Update Tutorial_For_HiddifyNext.url. 

* Update آموزش هیدیفای‌نکست فارسی.url. 

* Update آموزش هیدیفای‌نکست فارسی لینوکس.desktop. 

* Update README_fa.md. 

* Update README_fa.md. 

* Update README_ru.md. 

* Update README_cn.md. 



## v0.9.2 (2023-10-15)

#### Other

* Fix ndk setup. 

* Fix android arm bug. 



## v0.9.1 (2023-10-15)

#### Other

* Update README_cn.md. 

* Update README.md. 

* Update README_fa.md. 

* Update README.md. 

* Update README.md. 

* Update README_ru.md. 

* Update README_cn.md. 

* Update README_fa.md. 

* Update README.md. 

* Delete docs/file. 

* Google play badge. 

* Delete docs/google-play-badge1.png. 

* Upload google play badge. 

* Create file. 

* Delete docs/google-play-badge.png. 

* Fix ci. 

* Change ndk setup. 

* Update dependencies. 

* Update README_ru.md. 

* Update README_cn.md. 

* Update README_ru.md. 

* Update README_ru.md. 

* Change desktop error handling. 

* Fix android bugs. 

* Update README.md. 

* Update README_cn.md. 

* Update README_ru.md. 

* Update README_ru.md. 

* Update README_cn.md. 

* Update README_fa.md. 

* Update README.md. 

* Delete Russian_Flag.png. 

* Add Russian flag. 

* Delete docs/file. 

* Create README_ru.md. 

* Delete REAMME_ru.md. 

* Create REAMME_ru.md. 

* Update README_cn.md. 

* Update README_fa.md. 

* Update README_fa.md. 

* Update README.md. 

* Update README_cn.md. 

* Update README_cn.md. 

* Update README_fa.md. 

* Update README.md. 

* Update README.md. 

* Update file. 

* Uplaod a badge for google play. 

* Delete google-play-badge.png. 

* Add files via upload. 

* Create file. 

* Delete docs/google-play-badge.png. 

* Delete google-play-badge.png. 

* Add files via upload. 

* Update README_fa.md. 

* Update README.md. 

* Update README.md. 

* Create Chinese README_cn.md. 



## v0.8.12 (2023-10-13)

#### Fix

* Typo. 

* Bug. 

* Release names. 

#### Other

* Update readme. 

* Update core. 

* Update README_fa.md. 

* Update README_fa.md. 

* Update README.md. 

* Merge pull request #56 from solokot/main. 
  _Improvement of Russian translation_

* Improvement of Russian translation. 
  _Basically a replacement for machine automatic translation_

* Update README.md. 

* Update README_fa.md. 

* Update README_fa.md. 

* Update README.md. 

* Update README_fa.md. 

* Update README.md. 

* Update README.md. 

* Update README_fa.md. 

* Update README_fa.md. 

* Update README_fa.md. 

* Update README.md. 

* Update README_fa.md. 

* Update README.md. 

* Update README_fa.md. 

* Update README_fa.md. 

* Update README.md. 

* Update README_fa.md. 

* Update README_fa.md. 

* Update README.md. 

* Update README.md. 

* Update README_fa.md. 

* Update README.md. 

* Update README.md. 

* Update README_fa.md. 

* Update README_fa.md. 

* Update README_fa.md. 

* Fix bugs. 

* Change android signing. 

* Update README.md. 

* Update readme. 

* Update contribution guide. 

* Update README_fa.md. 

* Update README.md. 

* Update README_fa.md. 

* Update README_fa.md. 

* Update release_message.md. 

* Update README.md. 

* Update README_fa.md. 

* Update README_fa.md. 

* Update README.md. 

* Update README_fa.md. 

* Update release template. 



## v0.8.11 (2023-10-08)

#### Changes

* Remove auto release message. 



## v0.8.10 (2023-10-08)

#### Fix

* Release changelog. 



## v0.8.9 (2023-10-08)

#### Fix

* Missing libs. 



## v0.8.8 (2023-10-08)

#### Fix

* Release bug. 



## v0.8.7 (2023-10-08)

#### Fix

* Release message. 



## v0.8.6 (2023-10-08)

#### Fix

* Windows build. 

* Build issue. 

#### Other

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Update release_message.md. 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Update release_message.md. 

* Update README.md. 

* Update README_fa.md. 

* Delete docs/note. 

* Add files via upload. 

* Create note. 

* Update contribute.md. 

* Update README.md. 

* Delete assets/images/google-play-badge.png. 

* Update README_fa.md. 

* Update README.md. 

* Update release_message.md. 

* Update release_message.md. 

* Update release_message.md. 

* Fix build. 



## v0.8.5 (2023-10-07)

#### Fix

* Bug. 



## v0.8.4 (2023-10-07)

#### Fix

* Translate. 



## v0.8.3 (2023-10-07)

#### Other

* Add release message  and help. 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Fix bugs. 

* Update release_message.md. 

* Update release_message.md. 

* Update README_fa.md. 

* Update README.md. 

* Update release_message.md. 

* Update release_message.md. 

* Create release_message.md. 

* Add google play badge to assets. 

* Update README.md. 

* Update README_fa.md. 

* Update README_fa.md. 

* Update README.md. 

* Update README.md. 

* Create contribute.md. 

* Update README_fa.md. 

* Update README.md. 

* Update README_fa.md. 

* Update README_fa.md. 

* Update README.md. 

* Update README.md. 

* Update README_fa.md. 

* Add feature request template. 

* Fix issue template. 

* Add issue template. 



## v0.8.2 (2023-10-07)

#### Fix

* Hysteria2 and some links. 

#### Other

* Update README_fa.md. 

* Update README_fa.md. 

* Update README_fa.md. 

* Update README.md. 

* Update README.md. 

* Update README.md. 

* Update README.md. 

* Update README.md. 

* Update README.md. 

* Update README.md. 

* Update README.md. 

* Update README.md. 

* Update README.md. 

* Update README.md. 

* Update README.md. 

* Create README_fa.md. 

* Update README.md. 

* Update README.md. 

* Update README.md. 
  _Add some features to the readme_

* Add debug export to clipboard. 



## v0.8.1 (2023-10-06)

#### New

* Add chinese lang. 

#### Fix

* Chinese translation. 

#### Other

* Update core 0.5.1. 

* Fix floating number sub info header. 

* Add russian. 

* Add google play descriptions. 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 



## v0.8.0 (2023-10-05)

#### New

* Add russian lang. 

#### Other

* Add proxy tag sanitization. 

* Fix bugs. 

* Add ignore app update version. 

* Add new protocols to link parser. 

* Auto update translations on release. 

* Update translation. 

* Remove param in ru translation. 



## v0.7.2 (2023-10-04)

#### Other

* Fix bugs. 



## v0.7.1 (2023-10-03)

#### Other

* Fix log and analytics bugs. 



## v0.7.0 (2023-10-03)

#### New

* Add support of some exception panel with zero usage. 

#### Other

* Fix translation bug. 

* Improve error handling and presentation. 

* Add retry for network ops. 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Add local profile. 

* Add auto translator. 

* Add auto translate. 



## v0.6.0 (2023-09-30)

#### Other

* Fix minor bugs. 

* Add scheduled profile update. 

* Update dependencies. 

* Refactor profile details page. 



## v0.5.11 (2023-09-22)

#### Other

* Fix android bundle abi. 

* Bump core version. 



## v0.5.10 (2023-09-22)

#### Other

* Fix minor bugs. 

* Fix profile update bug. 



## v0.5.9 (2023-09-22)

#### Other

* Add build number. 



## v0.5.8 (2023-09-22)

#### New

* Add crashlytics. 

* Add support for base64 sublink for header from content. 

* Add profile headers from comments in response! good for hosting in github and show information. 

* Automated version release. 

* Send release versions only to play market add pre-release version. 

#### Changes

* Change invalid dns 235.5.5.5 to 8.8.8.8. 

#### Fix

* Improve routing accessibility and logs. 

* Minor bugs. 

* Prefs persistence. 

* Crashlytics. 

* App update url. 

* Small profiles. 

* Makefile vars. 

* Adaptive icon. 

* Pre-release. 

* Typo in adaptive icon. 

* If .dev is exist in the version do not show update needed. 

* Keep the link as it is. fix the issue with & 

* Dependency issue. 

* Remove extra print. 

* Bug in get headers from body. 

* Bug ini ci to google play. 

* Tag version issue. 

* Ci bug. 

* Remove comments. 

* Bug. 

#### Other

* Fix ci. 

* Fix false-positive error reports. 

* Change build setup. 

* Fix minor bugs. 

* Refactor app update. 

* Fix sentry dart plugin upload. 

* Fix ci debug symbols upload. 

* Add sentry provider observer. 

* Ci: add sentry debug info upload. 

* Update dependencies and general fixes. 

* Chore: bump agp version. 

* Ci: fix env. 

* Ci: add dsn env. 

* Feat: add region and terms to intro. 

* Update ci.yml. 

* Build: add sentry dsn. 

* Feat: add intro screen. 

* Feat: add sentry. 

* Ci: bump macos version. 

* Feat: update profile when adding preexisting url. 

* Publish draft even with error. 

* Update version of core. 

* Merge branch 'main' of hiddify-github:hiddify/hiddify-next. 

* Add firebase. 

* Update translation. 

* Refactor: version presentation. 

* Perf: improve header parser. 

* Feat: remove check for updates in market releases. 

* Better manage the market release. 

* Update. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-next. 

* Improve accessability. 

* Fix per-app proxy selection. 

* Add android per-app proxy. 

* Add basic flavors. 

* Update Makefile. 

* Update ci.yml. 

* Update ci.yml. 

* Update Makefile. 

* Update ci.yml. 

* Update ci.yml. 

* Update README.md. 

* Add accessability semantics. 

* Add support for fragment in the url. 



## v0.1.0 (2023-09-11)

#### New

* Add signing to android. 

* Add android universal build also. 

* Add change in network entitlements. 

* Change logo icon to next. 

* Add cache for speed up build process. 

* Add windows portable version. 

* Add libclash. 

* Add as draft release. 

* Make better ci and building applications. 

#### Changes

* Change windows logo. 

* Change macos build  to flutter_distributor. 

* Remove x86 builds since flutter does not support. 

* Add x64 to the name. 

* Update makefile. 

#### Fix

* Space bugs in some panels. 

* Aab. 

* Aab build. 

* Universal sign. 

* KeystoreProperties. 

* Name issue. 

* Revert package name change. 

* Name. 

* Geosite download. 

* Windows portable bug. 

* Change name bug. 

* Setup exe files. 

* Libclash.so. 

* Linux AppImage. 

* Error. 

* Category in linux. 

* Add fuse for linux. 

* Icon. 

* Linux logo. 

* Android. 

* Makefile error. 

#### Other

* Release v0.1.0. 

* Fix ci build. 

* Update ci. 

* Add core version. 

* Fix barrel file. 

* Change proxies lifecycle. 

* Add service restart. 

* Remove notification service. 

* Change android notification permission. 

* Add android service restart. 

* Change mark new profile active. 

* Handle unlimited. 

* Update upload download link stats. 

* Update Translations. 

* Remove // TODO add content disposition parsing. 

* Add content-disposition for profile title. 

* Update README.md. 

* Add hysteria2. 

* Fix android build connection. 

* Add android connection shortcut. 

* Add desktop autostart. 

* Add android boot receiver. 

* Add android proxy service. 

* Add android battery optimizations settings. 

* Change sharedpreferences to unify with android. 

* Add vclibs. 

* Update dependencies. 

* Add submodule. 

* Fix translation code gen. 

* Change prefs. 

* Change default config options. 

* Remove string casing. 

* Update ci.yml. 

* Remove caching. 

* Change core prefs to use code generation. 

* Fix custom lint. 

* Fix general issues. 

* Remove vclibs. 

* Update README.md. 

* Fix blank screen. 

* Add proxies sort. 

* Refactor preferences. 

* Update dependencies. 

* Add more config options to settings. 

* Add tun implementation option. 

* Add android power manager. 

* Add android quick tile. 

* Fix macos dependencies. 

* Fix mac build. 

* Fix build. 

* Change system tray icon. 

* Fix riverpod code generation. 

* Remove unnecessary config options. 

* Add accessability semantics. 

* Update dependencies. 

* Add config options. 

* Add pref utilities. 

* Add stats overview. 

* Update Translations. 

* Fix android outbounds view. 

* Remove unnecessary options. 

* Change proxies flow. 

* Add android command client support. 

* Update README.md. 

* Add status command receiver. 

* Add hiddify deeplink. 

* Add macos deeplink support. 

* Add singbox deeplink. 

* Change error prompts. 

* Fix url parser. 

* Remove unnecessary prefs. 

* Update dependencies. 

* Make AppImage zipped for preserving permission in linux. 

* Add user agent. 

* Fix uri launch. 

* Update ci flutter version. 

* Fix macos silent start. 

* Change proxies page. 

* Fix desktop connection error msg. 

* Add button tooltips. 

* Fix logging. 

* Create dependabot.yml. 

* Create CODE_OF_CONDUCT.md. 

* Fix aab. 

* Add aab file. 

* Change windows-portable name to HiddifyNext-portable. 

* Add debug mode. 

* Add misc settings ui. 

* Remote unnecessary logs. 

* Add misc preferences. 

* Add directory options. 

* Fix linux build. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-next. 

* Fix android builds. 

* Fix android splash screen. 

* Update icons. 

* Fix windows executable build. 

* Remove unnecessary build steps. 

* Remove build number from appbar. 

* Update readme. 

* Change desktop directories. 

* Remove desktop notifications. 

* Force same version code for all platforms. 

* Add more logs. 

* Add log timestamp. 

* Update icons. 

* Remove drawer branding. 

* Add download section in readme. 

* Fix name of universal apk. 

* Fix order. 

* Update readme. 

* Update logging. 

* Update geo assets url. 

* Change linux directories. 

* Update icon. 

* Update icon. 

* Update logo for all platforms. 

* Revert name in macos. 

* Temporary disable app sandbox. 

* Change name. 

* Update Release.entitlements to fix binding issue. 

* Merge pull request #5 from evstegneych/main. 
  _add macos option_

* Add macos option. 

* Update ci flutter version. 

* Update kotlin version. 

* Update other dependencies. 

* Update dependencies. 

* Update flutter version. 

* Update LICENSE.md. 

* Add build option for ios but not tested. 

* Return: build for all. 

* Fix build for macos. 

* Fix ci. 

* Migrate to singbox. 

* Fix routing. 

* Fix connection button text casing. 

* Add update checking. 

* Add separate page for clash overrides. 

* Add version number to appbar. 

* Add more icons. 

* Add sort limited profiles last. 

* Fix profile sort icon. 

* Fix profile traffic ratio. 

* Add profiles sort option. 

* Refactor profile addition flow. 

* Add extra profile metadata. 

* Fix linux deep link service. 

* Refactor profile tile. 

* Add locale based font. 

* Fix linux startup. 

* Update dependencies. 

* Add about page. 

* Fix linux notifications. 

* Build all. 

* Hard coding. 

* Add png. 

* Update ci.yml. 

* Update ci.yml. 

* Update ci.yml. 

* Update ci.yml. 

* Update ci.yml. 

* Update ci.yml. 

* Update ci.yml. 

* Update ci.yml. 

* Update Makefile. 

* Update ci.yml. 

* Update Makefile. 

* Update ci.yml. 

* Update ci.yml. 

* Update Makefile. 

* Update ci.yml. 

* Update Makefile. 

* Fix makefile. 

* Fix actions. 

* Fix actions. 

* Fix actions. 

* Update build setup. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-next. 

* Create LICENSE.md. 

* Add core submodule. 

* Remove core libs. 

* Update Makefile. 

* Update Makefile. 

* Remove c install. 

* Update make. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-next. 

* Add Persian font. 

* Update dependencies. 

* Update to libclash. 

* Add cache. 

* Add: new action. 

* Add write permission. 

* Fix. 

* Modify. 

* Fix. 

* Update. 

* Fix android build. 

* Fix code gen bug. 

* Update ci.yml. 

* Update ci.yml. 

* Fix CI. 

* Fix CI. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-next. 

* Update ci.yml. 

* Update ci.yml. 

* Fix CI. 

* Update ci.yml. 

* Update ci.yml. 

* Add CI. 

* Add silent start for desktop. 

* Update readme. 

* Add headless mode to desktop. 

* Update dependencies. 

* Add distribution setup for windows. 

* Add Farsi(fa) language. 

* Merge branch 'main' of https://github.com/hiddify/hiddify-next. 

* Initial commit. 

* Initial. 



