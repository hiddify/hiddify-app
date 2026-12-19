package com.hiddify.hiddify.widget

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The widget shows the largest form that fits its size whole. The 4x2 with the row of
 * buttons cut its Hi button's column (the state behind the button, the ping a sliver), and a
 * picked size larger than the widget cut the Hi button in half.
 */
class HomeWidgetFitTest {
    private val profile = """{"profile":"P","profileId":"p","remote":true,"usage":0.4,"usageText":"4 GB / 10 GB",
               "remainText":"18 days","proxy":"DE","group":"Fastest","flag":"🇩🇪"}"""
    private val connected = WidgetState(JSONObject(profile), "on", "Connected", 113)
    private val chained = WidgetState(
        JSONObject("""{"profile":"P","proxy":"DE","chain":"extra","chainName":"Extra security","chainState":"on"}"""),
        "on", "Connected", 113,
    )

    private fun pick(width: Float, height: Float, s: WidgetState = connected, fixed: WidgetSize? = null, buttons: Boolean = false) =
        HomeWidget.pick(HomeWidget.fitsUpTo(fixed, buttons), width, height, s)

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
    fun `a picked size larger than the widget gives way`() {
        // the lab's 4x2, 190 dp high, set to the 4x3 layout on the settings screen
        val fit = pick(357f, 190f, fixed = WidgetSize.Large)
        assertEquals(WidgetSize.Medium, fit.size)
        assertWhole(fit, 357f, 190f)
    }

    @Test
    fun `a picked size never shows a larger one`() {
        assertEquals(WidgetSize.Small, pick(400f, 600f, fixed = WidgetSize.Small).size)
    }

    @Test
    fun `the wide bar keeps the state and puts the ping at its end`() {
        assertEquals(HomeWidget.Fit(WidgetSize.Tiny, wide = true), pick(330f, 70f))
        assertEquals(HomeWidget.Fit(WidgetSize.Tiny), pick(180f, 70f))
    }

    @Test
    fun `the 2x2 shows the 2x2 layout`() {
        assertEquals(WidgetSize.Small, pick(170f, 170f).size)
    }

    @Test
    fun `the chain's row on the 4x2 needs its room`() {
        val plain = HomeWidget.room(HomeWidget.Fit(WidgetSize.Medium, sub = false), connected)
        val chain = HomeWidget.room(HomeWidget.Fit(WidgetSize.Medium, sub = false), chained)
        assertTrue(chain.height > plain.height)
    }

    @Test
    fun `whatever the size, the form shown fits it`() {
        for (s in listOf(connected, chained)) for (buttons in listOf(false, true)) {
            for (width in listOf(120f, 180f, 260f, 330f, 400f)) {
                for (height in listOf(50f, 100f, 150f, 180f, 200f, 260f, 300f, 360f, 420f)) {
                    assertWhole(HomeWidget.pick(HomeWidget.fitsUpTo(null, buttons), width, height, s), width, height, s)
                }
            }
        }
    }

    @Test
    fun `the user's buttons keep their row on the 4x2, connected or not`() {
        // the lab's 4x2: with the ping in the row it stays when the connection comes; the use gives way
        val off = WidgetState(JSONObject("""{"profile":"P","remote":true,"usageText":"4 GB / 10 GB"}"""), "off", "Tap to connect", null)
        // and when its shield button turns extra security on: the hop is named over the server
        for (s in listOf(off, connected, chained)) {
            assertEquals(HomeWidget.Fit(WidgetSize.Medium, sub = false, row = true), pick(358f, 190f, s, buttons = true))
        }
        // without them the use is worth more than the lone button that opens the app
        assertEquals(HomeWidget.Fit(WidgetSize.Medium), pick(358f, 190f))
    }

    @Test
    fun `the widget keeps its form when it connects`() {
        // the lab's 4x3 showed the 4x4 layout without the use while off, the 4x3 with it once on
        val off = WidgetState(JSONObject(profile), "off", "Tap to connect", null)
        for (buttons in listOf(false, true)) {
            for (width in listOf(120f, 180f, 260f, 358f)) {
                for (height in listOf(50f, 100f, 150f, 180f, 190f, 220f, 291f, 330f, 400f)) {
                    assertEquals("$width x $height", pick(width, height, off, buttons = buttons), pick(width, height, connected, buttons = buttons))
                }
            }
        }
        assertEquals(WidgetSize.Large, pick(358f, 291f, off).size)
    }

    @Test
    fun `no more forms than a RemoteViews takes`() {
        assertTrue(HomeWidget.fitsUpTo(null, buttons = true).size <= 16)
    }
}
