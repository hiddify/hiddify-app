package com.hiddify.hiddify.widget

import org.junit.Assert.assertEquals
import org.junit.Test

/** #2805: each widget keeps the size and the buttons the user chose for it. */
class WidgetConfigTest {
    @Test
    fun `a widget never set up is the plain widget`() {
        assertEquals(WidgetConfig.DEFAULT, WidgetConfig.parse(null))
        assertEquals(WidgetConfig.DEFAULT, WidgetConfig.parse("not json"))
    }

    @Test
    fun `size and buttons come back in their order`() {
        val config = WidgetConfig(WidgetSize.Large, listOf(WidgetAction.Lan, WidgetAction.Connect, WidgetAction.KillSwitch))
        assertEquals(config, WidgetConfig.parse(config.toJson()))
    }

    @Test
    fun `auto size, unknown and repeated buttons`() {
        val config = WidgetConfig.parse("""{"size":"","actions":["lan","gone","lan","ipv6"]}""")
        assertEquals(WidgetConfig(null, listOf(WidgetAction.Lan, WidgetAction.Ipv6)), config)
    }

    @Test
    fun `the profile and update buttons of an older build are left out, as they are on the profile card`() {
        val config = WidgetConfig.parse("""{"size":"Medium","actions":["profile","connect","update"]}""")
        assertEquals(WidgetConfig(WidgetSize.Medium, listOf(WidgetAction.Connect)), config)
    }

    @Test
    fun `the setting keys are the ones the app takes (QuickToggle)`() {
        assertEquals(
            setOf("extra", "unblocker", "ipv6", "apps", "lan", "killswitch", "mode"),
            WidgetAction.values().filter { it.toggle }.map { it.key }.toSet(),
        )
    }
}
