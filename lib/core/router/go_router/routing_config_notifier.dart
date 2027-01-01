import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/adaptive_layout/my_adaptive_layout.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/go_router/helper/active_breakpoint_notifier.dart';
import 'package:hiddify/core/router/go_router/helper/custom_transition.dart';
import 'package:hiddify/core/router/go_router/refresh_listenable.dart';
import 'package:hiddify/features/about/widget/about_page.dart';
import 'package:hiddify/features/app_based_routing/overview/app_list_page.dart';
import 'package:hiddify/features/connections/widget/connections_page.dart';
import 'package:hiddify/features/filternet/widget/filternet_report_page.dart';
import 'package:hiddify/features/home/widget/home_page.dart';
import 'package:hiddify/features/home_widget/home_widget_links.dart';
import 'package:hiddify/features/intro/widget/intro_page.dart';
import 'package:hiddify/features/kill_switch/widget/kill_switch_page.dart';
import 'package:hiddify/features/leak_test/widget/leak_test_page.dart';
import 'package:hiddify/features/log/overview/logs_page.dart';
import 'package:hiddify/features/network_check/widget/network_check_page.dart';
import 'package:hiddify/features/panel/overview/panel_page.dart';
import 'package:hiddify/features/panel/overview/panel_protocols_page.dart';
import 'package:hiddify/features/profile/details/profile_details_page.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_page.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_page.dart';
import 'package:hiddify/features/route_rules/notifier/rule_notifier.dart';
import 'package:hiddify/features/route_rules/overview/generic_list_page.dart';
import 'package:hiddify/features/route_rules/overview/package_names_page.dart';
import 'package:hiddify/features/route_rules/overview/rule_page.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/overview/sections/advanced_page.dart';
import 'package:hiddify/features/settings/overview/sections/chain_options_page.dart';
import 'package:hiddify/features/settings/overview/sections/dns_options_page.dart';
import 'package:hiddify/features/settings/overview/sections/general_page.dart';
import 'package:hiddify/features/settings/overview/sections/inbound_options_page.dart';
import 'package:hiddify/features/settings/overview/sections/auto_select_page.dart';
import 'package:hiddify/features/settings/overview/sections/routing_options_page.dart';
import 'package:hiddify/features/settings/overview/sections/subscription_page.dart';
import 'package:hiddify/features/settings/overview/sections/tls_tricks_page.dart';
import 'package:hiddify/features/settings/overview/settings_page.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'routing_config_notifier.g.dart';

// each branch in go router has its own focus scope
final branchesScope = <String, FocusScopeNode>{
  'home': FocusScopeNode(),
  'profiles': FocusScopeNode(),
  'connections': FocusScopeNode(),
  'panel': FocusScopeNode(),
  'settings': FocusScopeNode(),
  'logs': FocusScopeNode(),
  'about': FocusScopeNode(),
};

// when the routing config is not yet initialized, this config is used
final loadingConfig = RoutingConfig(
  routes: <RouteBase>[GoRoute(path: '/home', builder: (context, state) => const Material())],
);

/// The branches of the shell, in the order of the bottom bar or the side menu. The profiles and the internal panel are
/// in the side menu only while there is a profile, and while the panel is on.
List<String> branchNames({required bool isMobileBreakpoint, required bool showProfilesAction, required bool showPanelAction}) =>
    isMobileBreakpoint
    ? const ['home', 'settings']
    : [
        'home',
        if (showProfilesAction) 'profiles',
        'connections',
        if (showPanelAction) 'panel',
        'settings',
        'logs',
        'about',
      ];

/// The page [from] has in the other layout is at [to] in this one: a location kept from before the layout
/// changed goes there. Without it the location is an error, whose page takes the place of the shell and
/// closes every dialog.
GoRoute _movedTo({required String from, required String to}) => GoRoute(
  path: from,
  redirect: (_, state) => state.pathParameters.entries.fold<String>(
    to,
    (path, parameter) => path.replaceFirst(':${parameter.key}', Uri.encodeComponent(parameter.value)),
  ),
);

/// The routes, which are others on a phone, on a wider window and without any profile: they are made again
/// when one of these changes (a rotated phone, a resized window, the first profile added).
///
/// Dialogs, bottom sheets and pages pushed on the root navigator belong to the page under them, the shell, and
/// close with it. go_router takes a shell with another key for another page, so the new routes reuse the keys
/// of the shell and of its branches, and every location of one layout exists in the other ([_movedTo]).
@Riverpod(keepAlive: true)
class RoutingConfigNotifier extends _$RoutingConfigNotifier {
  final _shellKey = GlobalKey<StatefulNavigationShellState>(debugLabel: 'shell');
  final _branchKeys = {for (final name in branchesScope.keys) name: GlobalKey<NavigatorState>(debugLabel: name)};
  bool _routesMade = false;

  @override
  RoutingConfig build() {
    final isMobileBreakpoint = ref.watch(isMobileBreakpointProvider);
    final bool showProfilesAction;
    if (isMobileBreakpoint == true) {
      showProfilesAction = false;
    } else {
      final hasAnyProfile = ref.watch(hasAnyProfileProvider);
      // the first routes wait until it is known which they are. Later ones do not: the loading page would
      // take the place of the shell and close every dialog
      if (!_routesMade && !hasAnyProfile.hasValue && !hasAnyProfile.hasError) return loadingConfig;
      showProfilesAction = hasAnyProfile.value ?? false;
    }
    if (isMobileBreakpoint == null) return loadingConfig;
    _routesMade = true;
    // a phone has no side menu: the panel stays in the advanced settings there
    final showPanelAction = !isMobileBreakpoint && ref.watch(ConfigOptions.allowConnectionFromLan);
    final panelRoutes = <GoRoute>[
      GoRoute(
        name: 'panelProtocols',
        path: 'protocols',
        pageBuilder: (_, state) => customTransition(TransitionType.slide, state.pageKey, const PanelProtocolsPage()),
      ),
    ];
    late final RoutingConfig config;
    return config = RoutingConfig(
      redirect: (context, state) {
        // fix path-parameters for deep link
        String? url;
        if (LinkParser.protocols.contains(state.uri.scheme)) {
          // Android & iOS deep link
          url = state.uri.toString();
        } else if (PlatformUtils.isDesktop && newUrlFromAppLink.isNotEmpty) {
          // Desktops deep link
          url = newUrlFromAppLink;
          newUrlFromAppLink = '';
        } else if (state.uri.queryParameters['url'] != null) {
          // Get the configured URL for intro
          url = state.uri.queryParameters['url'];
        }

        if (!ref.read(Preferences.introCompleted)) {
          // Intro is not completed
          return url != null ? '/intro?url=${Uri.encodeComponent(url)}' : '/intro';
        } else if (state.matchedLocation == '/intro') {
          // Intro is completed
          // Current page in '/intro'
          if (url != null && LinkParser.isImport(url)) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) =>
                  ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile(url: url, triggeredByDeepLink: true),
            );
          }
          return '/home';
        } else if (url != null && isHomeWidgetLink(Uri.parse(url))) {
          // A tap on a home screen widget
          return homeWidgetLinkLocation(ref, Uri.parse(url));
        } else if (url != null && LinkParser.isImport(url)) {
          // Auto import profile from url
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile(url: url, triggeredByDeepLink: true),
          );
          return '/home';
        } else if (url != null) {
          final uri = Uri.parse(url);
          final path = uri.path + (uri.hasQuery ? "?${uri.query}" : "");
          return path;
        } else if (state.matchedLocation.contains('chain-options') &&
            (ref.watch(hasAnyProfileProvider).value == false)) {
          // Prevent showing chainOptions while hasAnyProfile == false
          return '/settings';
        }
        return null;
      },
      routes: <RouteBase>[
        StatefulShellRoute.indexedStack(
          key: _shellKey,
          builder: (_, _, navigationShell) => MyAdaptiveLayout(
            navigationShell: navigationShell,
            isMobileBreakpoint: isMobileBreakpoint,
            showProfilesAction: showProfilesAction,
            showPanelAction: showPanelAction,
          ),
          branches: <StatefulShellBranch>[
            StatefulShellBranch(
              navigatorKey: _branchKeys['home'],
              routes: <GoRoute>[
                GoRoute(
                  name: 'home',
                  path: '/home',
                  builder: (_, _) => FocusScope(node: branchesScope['home'], child: const HomePage()),
                  routes: <GoRoute>[
                    GoRoute(
                      name: 'proxies',
                      path: 'proxies',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.fade, state.pageKey, const ProxiesOverviewPage()),
                    ),
                    GoRoute(
                      name: 'leakTest',
                      path: 'leak-test',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const LeakTestPage()),
                    ),
                    GoRoute(
                      name: 'networkCheck',
                      path: 'network-check',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const NetworkCheckPage()),
                    ),
                    // on a phone the home page's button opens it; wider, it is in the side menu
                    if (isMobileBreakpoint)
                      GoRoute(
                        name: 'connections',
                        path: 'connections',
                        pageBuilder: (_, state) =>
                            customTransition(TransitionType.slide, state.pageKey, const ConnectionsPage()),
                      ),
                    if (isMobileBreakpoint)
                      GoRoute(
                        name: 'profileDetails',
                        path: 'profile-details/:id',
                        pageBuilder: (_, state) => customTransition(
                          TransitionType.fade,
                          state.pageKey,
                          ProfileDetailsPage(
                            id: state.pathParameters['id']!,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            if (showProfilesAction)
              StatefulShellBranch(
                navigatorKey: _branchKeys['profiles'],
                routes: <GoRoute>[
                  GoRoute(
                    name: 'profiles',
                    path: '/profiles',
                    builder: (_, _) => FocusScope(node: branchesScope['profiles'], child: const ProfilesPage()),
                    routes: <GoRoute>[
                      GoRoute(
                        name: 'profileDetails',
                        path: 'profile-details/:id',
                        pageBuilder: (_, state) => customTransition(
                          TransitionType.fade,
                          state.pageKey,
                          ProfileDetailsPage(
                            id: state.pathParameters['id']!,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            if (!isMobileBreakpoint)
              StatefulShellBranch(
                navigatorKey: _branchKeys['connections'],
                routes: <GoRoute>[
                  GoRoute(
                    name: 'connections',
                    path: '/connections',
                    builder: (_, _) =>
                        FocusScope(node: branchesScope['connections'], child: const ConnectionsPage()),
                  ),
                ],
              ),
            if (showPanelAction)
              StatefulShellBranch(
                navigatorKey: _branchKeys['panel'],
                routes: <GoRoute>[
                  GoRoute(
                    name: 'panel',
                    path: '/panel',
                    builder: (_, _) => FocusScope(node: branchesScope['panel'], child: const PanelPage()),
                    routes: panelRoutes,
                  ),
                ],
              ),
            StatefulShellBranch(
              navigatorKey: _branchKeys['settings'],
              routes: <GoRoute>[
                GoRoute(
                  name: 'settings',
                  path: '/settings',
                  builder: (_, _) => FocusScope(node: branchesScope['settings'], child: SettingsPage()),
                  routes: <GoRoute>[
                    GoRoute(
                      name: 'general',
                      path: 'general',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const GeneralPage()),
                    ),
                    GoRoute(
                      name: 'autoSelect',
                      path: 'auto-select',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const AutoSelectPage()),
                    ),
                    GoRoute(
                      name: 'routingOptions',
                      path: 'routing-options',
                      pageBuilder: (_, state) => customTransition(
                        TransitionType.slide,
                        state.pageKey,
                        RoutingOptionsPage(routeRule: state.uri.queryParameters['routeRule']),
                      ),
                      routes: <GoRoute>[
                        GoRoute(
                          name: 'rule',
                          path: 'rule/:orderId',
                          pageBuilder: (_, state) {
                            final orderIdString = state.pathParameters['orderId']!;
                            return customTransition(
                              TransitionType.slide,
                              state.pageKey,
                              RulePage(ruleListOrder: orderIdString != 'new' ? int.tryParse(orderIdString) : null),
                            );
                          },
                          onExit: (context, state) async {
                            // the page stays, only the routes were made again
                            if (!identical(this.state, config)) return true;
                            final t = ref.read(translationsProvider).requireValue;
                            final orderId = int.tryParse(state.pathParameters['orderId']!);
                            final isRuleEdited = ref.read(isRuleEditedProvider(orderId));
                            if (orderId != null && isRuleEdited) {
                              await ref.read(ruleNotifierProvider(orderId).notifier).save();
                              ref
                                  .read(inAppNotificationControllerProvider)
                                  .showSuccessToast(t.common.msg.autoSave.success);
                            }
                            return true;
                          },
                          routes: <GoRoute>[
                            GoRoute(
                              name: 'genericList',
                              path: 'generic-list/:ruleEnum',
                              pageBuilder: (_, state) {
                                final orderId = int.tryParse(state.pathParameters['orderId']!);
                                final ruleEnum = RuleEnum.values.byName(state.pathParameters['ruleEnum']!);
                                return customTransition(
                                  TransitionType.slide,
                                  state.pageKey,
                                  GenericListPage(ruleListOrder: orderId, ruleEnum: ruleEnum),
                                );
                              },
                            ),
                            GoRoute(
                              name: 'packageNames',
                              path: 'package-names',
                              pageBuilder: (_, state) => customTransition(
                                TransitionType.slide,
                                state.pageKey,
                                PackageNamesPage(ruleListOrder: int.tryParse(state.pathParameters['orderId']!)),
                              ),
                            ),
                          ],
                        ),
                        // the connections page, open on its route test; here at any
                        // width, so back returns to the rules
                        GoRoute(
                          name: 'routeTest',
                          path: 'route-test',
                          pageBuilder: (_, state) =>
                              customTransition(TransitionType.slide, state.pageKey, const ConnectionsPage(openRouteTest: true)),
                        ),
                        GoRoute(
                          name: 'appList',
                          path: 'app-list',
                          pageBuilder: (_, state) =>
                              customTransition(TransitionType.slide, state.pageKey, const AppListPage()),
                        ),
                      ],
                    ),
                    GoRoute(
                      name: 'dnsOptions',
                      path: 'dns-options',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const DnsOptionsPage()),
                    ),
                    GoRoute(
                      name: 'inboundOptions',
                      path: 'inbound-options',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const InboundOptionsPage()),
                    ),
                    GoRoute(
                      name: 'tlsTricks',
                      path: 'tls-tricks',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const TlsTricksPage()),
                    ),
                    GoRoute(
                      name: 'advanced',
                      path: 'advanced',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const AdvancedPage()),
                      routes: <GoRoute>[
                        GoRoute(
                          name: 'filternet',
                          path: 'filternet',
                          pageBuilder: (_, state) =>
                              customTransition(TransitionType.slide, state.pageKey, const FilternetReportPage()),
                        ),
                        // on, it has a place of its own in the side menu
                        if (!showPanelAction)
                          GoRoute(
                            name: 'panel',
                            path: 'panel',
                            pageBuilder: (_, state) =>
                                customTransition(TransitionType.slide, state.pageKey, const PanelPage()),
                            routes: panelRoutes,
                          ),
                      ],
                    ),
                    GoRoute(
                      name: 'subscriptionOptions',
                      path: 'subscription',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const SubscriptionPage()),
                    ),
                    GoRoute(
                      name: 'killSwitchOptions',
                      path: 'kill-switch',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const KillSwitchPage()),
                    ),
                    GoRoute(
                      name: 'chainOptions',
                      path: 'chain-options',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const ChainOptionsPage()),
                    ),
                    if (isMobileBreakpoint) ...[
                      GoRoute(
                        name: 'logs',
                        path: 'logs',
                        pageBuilder: (_, state) =>
                            customTransition(TransitionType.slide, state.pageKey, const LogsPage()),
                      ),
                      GoRoute(
                        name: 'about',
                        path: 'about',
                        pageBuilder: (_, state) =>
                            customTransition(TransitionType.slide, state.pageKey, const AboutPage()),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            if (!isMobileBreakpoint) ...[
              StatefulShellBranch(
                navigatorKey: _branchKeys['logs'],
                routes: <GoRoute>[
                  GoRoute(
                    name: 'logs',
                    path: '/logs',
                    builder: (_, _) => FocusScope(node: branchesScope['logs'], child: const LogsPage()),
                  ),
                ],
              ),
              StatefulShellBranch(
                navigatorKey: _branchKeys['about'],
                routes: <GoRoute>[
                  GoRoute(
                    name: 'about',
                    path: '/about',
                    builder: (_, _) => FocusScope(node: branchesScope['about'], child: const AboutPage()),
                  ),
                ],
              ),
            ],
          ],
        ),
        if (isMobileBreakpoint) ...[
          _movedTo(from: '/profiles', to: '/home'),
          _movedTo(from: '/profiles/profile-details/:id', to: '/home/profile-details/:id'),
          _movedTo(from: '/connections', to: '/home/connections'),
          _movedTo(from: '/logs', to: '/settings/logs'),
          _movedTo(from: '/about', to: '/settings/about'),
        ] else ...[
          _movedTo(from: '/home/connections', to: '/connections'),
          _movedTo(from: '/settings/logs', to: '/logs'),
          _movedTo(from: '/settings/about', to: '/about'),
          if (showProfilesAction)
            _movedTo(from: '/home/profile-details/:id', to: '/profiles/profile-details/:id')
          else ...[
            _movedTo(from: '/home/profile-details/:id', to: '/home'),
            _movedTo(from: '/profiles', to: '/home'),
            _movedTo(from: '/profiles/profile-details/:id', to: '/home'),
          ],
        ],
        if (showPanelAction) ...[
          _movedTo(from: '/settings/advanced/panel', to: '/panel'),
          _movedTo(from: '/settings/advanced/panel/protocols', to: '/panel/protocols'),
        ] else ...[
          _movedTo(from: '/panel', to: '/settings/advanced/panel'),
          _movedTo(from: '/panel/protocols', to: '/settings/advanced/panel/protocols'),
        ],
        GoRoute(name: 'intro', path: '/intro', builder: (_, _) => const IntroPage()),
      ],
    );
  }
}
