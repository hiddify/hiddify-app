package com.hiddify.hiddify.utils

import com.hiddify.core.SetupOptions
import com.hiddify.hiddify.Settings
import com.hiddify.hiddify.bg.Bugs

/** The core's setup options, the same for the app's core and the VPN service's. */
fun coreSetupOptions(mode: Int, listen: String) = SetupOptions(
    basePath = Settings.baseDir,
    workingDir = Settings.workingDir,
    tempDir = Settings.tempDir,
    listen = listen,
    secret = "",
    debug = Settings.debugMode,
    mode = mode,
    fixAndroidStack = Bugs.fixAndroidStack,
    memoryLimit = DeviceMemory.limit,
    lowMemory = DeviceMemory.isLow,
    appVersion = "",
    appMarketingVersion = "",
)
