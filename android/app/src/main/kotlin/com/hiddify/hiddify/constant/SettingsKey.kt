package com.hiddify.hiddify.constant

object SettingsKey {
    private const val KEY_PREFIX = "flutter."

    const val SERVICE_MODE = "${KEY_PREFIX}service-mode"
    const val KILL_SWITCH = "${KEY_PREFIX}kill-switch"
    const val KILL_SWITCH_ALLOW_LAN = "${KEY_PREFIX}kill-switch-allow-lan"
    const val KILL_SWITCH_HOLD = "${KEY_PREFIX}kill-switch-hold"
    const val COMBINE_NETWORKS = "${KEY_PREFIX}network-bonding"
    const val EXTERNAL_CONTROL = "${KEY_PREFIX}external_control"
    const val ACTIVE_CONFIG_PATH = "${KEY_PREFIX}active_config_path"
    const val ACTIVE_PROFILE_NAME = "${KEY_PREFIX}active_profile_name"

    const val PER_APP_PROXY_ENABLED = "${KEY_PREFIX}per_app_proxy_enabled"
    const val PER_APP_PROXY_MODE = "${KEY_PREFIX}per_app_proxy_mode"
    const val PER_APP_PROXY_INCLUDE_LIST = "${KEY_PREFIX}per_app_proxy_include_list"
    const val PER_APP_PROXY_EXCLUDE_LIST = "${KEY_PREFIX}per_app_proxy_exclude_list"

    const val DEBUG_MODE = "${KEY_PREFIX}debug_mode"
    const val DISABLE_MEMORY_LIMIT = "${KEY_PREFIX}disable_memory_limit"
    const val DYNAMIC_NOTIFICATION = "${KEY_PREFIX}dynamic_notification"
    const val SYSTEM_PROXY_ENABLED = "${KEY_PREFIX}system_proxy_enabled"

    // cache

    const val STARTED_BY_USER = "${KEY_PREFIX}started_by_user"

    // native only, no "flutter." prefix: the app clears started_by_user on its own on a failure
    const val KILL_SWITCH_BLOCKED = "kill_switch_blocked"
    const val CONFIG_OPTIONS = "config_options_json"


    const val WORKING_DIR = "working_dir"
    const val BASE_DIR = "base_dir"
    const val TMP_DIR = "tmp_dir"

    const val GRPC_PORT = "grpc_port"
}