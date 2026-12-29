package com.hiddify.hiddify.widget

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Each widget shows the largest form, of any size, that fits the cells it got whole: so its own
 * size on its own cells, and a widget resized before 6.1 the size its box holds. The 4x2 with the
 * row of buttons cut its Hi button's column (the state behind the button, the ping a sliver).
 */
class HomeWidgetFitTest {
    private val profile = """{"profile":"P","profileId":"p","remote":true,"usage":0.4,"usageText":"4 GB / 10 GB",
               "remainText":"18 days","proxy":"DE","group":"Fastest","flag":"🇩🇪"}"""
    private val connected = WidgetState(JSONObject(profile), "on", "Connected", 113)
    private val chained = WidgetState(
        JSONObject("""{"profile":"P","proxy":"DE","chain":"extra","chainName":"Extra security","chainState":"on"}"""),
        "on", "Connected", 113,
    )

    private fun pick(width: Float, height: Float, s: WidgetState = connected, size: WidgetSize = WidgetSize.Medium, buttons: Boolean = false) =
        HomeWidget.pick(HomeWidget.fitsOf(size, buttons), width, height, s)

    /** Any size's forms, as the widget gets them ([HomeWidget.viewsFor]). */
    private fun pickAny(width: Float, height: Float, s: WidgetState = connected, buttons: Boolean = false) =
        HomeWidget.pick(WidgetSize.values().flatMap { HomeWidget.fitsOf(it, buttons) }, width, height, s)

    /**
     * The cells each size gets on phones, in dp: the least and the most seen, and Android's own
     * for a typical phone in portrait, (73 x cells - 16) x (118 x cells - 16).
     */
    private val cells = mapOf(
        WidgetSize.Small to listOf(170f to 170f, 180f to 200f, 130f to 220f),
        WidgetSize.Medium to listOf(330f to 170f, 330f to 179f, 400f to 200f, 276f to 220f),
        WidgetSize.Large to listOf(330f to 330f, 358f to 380f, 400f to 420f, 276f to 456f),
    )

    private fun assertWhole(fit: HomeWidget.Fit, width: Float, height: Float, s: WidgetState = connected) {
        val room = HomeWidget.room(fit, s)
        assertTrue("$fit needs $room, has ${width}x$height", room.width <= width && room.height <= height)
    }

    @Test
    fun `a short 4x2 drops the row before it cuts the ping`() {
        // the reporter's 4x2: 179 dp high
        val fit = pick(330f, 179f)
        assertEquals(WidgetSize.Medium, fit.size)
        assertFalse(fit.row)
        assertWhole(fit, 330f, 179f)
    }

    @Test
    fun `the row joins where there is room for it`() {
        val fit = pick(330f, 240f)
        assertEquals(WidgetSize.Medium, fit.size)
        assertTrue(fit.row)
    }

    @Test
    fun `each widget shows its own size, whatever its cells`() {
        for (size in WidgetSize.values()) {
            assertEquals(size, pick(100f, 100f, size = size).size)
            assertEquals(size, pick(600f, 600f, size = size).size)
        }
    }

    @Test
    fun `each size's cells show that size`() {
        for (s in listOf(connected, chained)) for (buttons in listOf(false, true)) {
            for ((size, list) in cells) for ((width, height) in list) {
                val fit = pickAny(width, height, s, buttons)
                assertEquals("$width x $height", size, fit.size)
                assertWhole(fit, width, height, s)
            }
        }
    }

    @Test
    fun `a 3 x 2 widget shows the 2x2, as the 4x2 cut its names there`() {
        assertEquals(WidgetSize.Small, pickAny(250f, 170f).size)
        assertEquals(WidgetSize.Small, pickAny(250f, 170f, buttons = true).size)
    }

    @Test
    fun `one row shows the bar, naming the proxy from 3 cells wide`() {
        // Android's own for 1 row in landscape (66 - 15), and a phone's in portrait; 3 cells and 4
        for (height in listOf(51f, 102f)) for (buttons in listOf(false, true)) {
            // 2 cells: the state or the ping alone
            assertEquals(HomeWidget.Fit(WidgetSize.Bar), pickAny(178f, height, buttons = buttons))
            for (width in listOf(203f, 357f)) {
                assertEquals(HomeWidget.Fit(WidgetSize.Bar, wide = true), pickAny(width, height, buttons = buttons))
            }
        }
        // two rows: the 2x2
        assertEquals(WidgetSize.Small, pickAny(267f, 220f).size)
    }

    @Test
    fun `a 3 cells wide widget, 4 rows high, shows the 4x4 with a row that fits`() {
        assertEquals(WidgetSize.Large, pickAny(262f, 355f).size)
        // 7 buttons and the one that opens the app: two rows of 4
        val eight = HomeWidget.fitsOf(WidgetSize.Large, true, rows = 2, perRow = 4)
        assertTrue(HomeWidget.pick(eight, 262f, 355f, connected).row)
        // the Hi button small there, for the use; full where the box is taller
        assertTrue(HomeWidget.pick(eight, 262f, 355f, connected).smallHi)
        assertFalse(HomeWidget.pick(eight, 262f, 420f, connected).smallHi)
        // 4 and that one: a row of 5, too wide for 3 cells; the 4x4 without it
        val five = HomeWidget.fitsOf(WidgetSize.Large, true, rows = 1, perRow = 5)
        assertFalse(HomeWidget.pick(five, 262f, 355f, connected).row)
    }

    @Test
    fun `the 2x2 has no row of buttons`() {
        assertTrue(HomeWidget.fitsOf(WidgetSize.Small, buttons = true).none { it.row })
    }

    @Test
    fun `a chain takes no room of its own on the 4x2`() {
        val plain = HomeWidget.room(HomeWidget.Fit(WidgetSize.Medium, sub = false), connected)
        val chain = HomeWidget.room(HomeWidget.Fit(WidgetSize.Medium, sub = false), chained)
        assertEquals(plain.height, chain.height)
    }

    @Test
    fun `the form shown fits the cells of its size`() {
        for (s in listOf(connected, chained)) for (buttons in listOf(false, true)) {
            for ((size, list) in cells) for ((width, height) in list) {
                assertWhole(pick(width, height, s, size, buttons), width, height, s)
            }
        }
    }

    @Test
    fun `the user's buttons keep their row on the 4x2, connected or not`() {
        // the lab's 4x2: with the ping in the row it stays when the connection comes; the use gives way
        val off = WidgetState(JSONObject("""{"profile":"P","remote":true,"usageText":"4 GB / 10 GB"}"""), "off", "Tap to connect", null)
        // and when its shield button turns extra security on: the hop is named over the server
        for (s in listOf(off, connected, chained)) {
            val fit = pick(358f, 190f, s, buttons = true)
            assertEquals(WidgetSize.Medium, fit.size)
            assertTrue(fit.row)
            // the use, where there is one to show, gives way
            if (s.usageText != null) assertFalse(fit.sub)
        }
        // without them the use is worth more than the lone button that opens the app
        assertEquals(HomeWidget.Fit(WidgetSize.Medium), pick(358f, 190f))
    }

    @Test
    fun `the 4x2 shows the buttons the user picked, as the widget gets its forms`() {
        val off = WidgetState(JSONObject(profile), "off", "Tap to connect", null)
        fun shown(count: Int, height: Float, s: WidgetState) =
            HomeWidget.pick(HomeWidget.fitsFor(WidgetAction.values().take(count)), 352f, height, s)
        for (s in listOf(off, connected)) {
            // one row on the lowest 4x2 seen; two on the reporter's, 202 dp high
            for ((counts, height) in listOf(1..4 to 170f, 1..7 to 202f)) for (count in counts) {
                val fit = shown(count, height, s)
                assertEquals("$count buttons, $height", WidgetSize.Medium, fit.size)
                assertTrue("$count buttons, $height", fit.row)
                assertWhole(fit, 352f, height, s)
            }
            // the use comes back where both fit
            assertTrue(shown(3, 210f, s).let { it.row && it.sub })
        }
    }

    @Test
    fun `the widget keeps its form when it connects`() {
        val off = WidgetState(JSONObject(profile), "off", "Tap to connect", null)
        for (buttons in listOf(false, true)) {
            for ((size, list) in cells) for ((width, height) in list) {
                assertEquals("$size $width x $height", pick(width, height, off, size, buttons), pick(width, height, connected, size, buttons))
            }
        }
    }

    @Test
    fun `no more forms than a RemoteViews takes`() {
        for (size in WidgetSize.values()) assertTrue(HomeWidget.fitsOf(size, buttons = true).size <= 16)
    }
}
