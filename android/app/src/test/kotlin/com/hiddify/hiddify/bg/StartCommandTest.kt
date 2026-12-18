package com.hiddify.hiddify.bg

import android.app.Service
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class StartCommandTest {
    @Test
    fun `a running service is sticky, so Android starts it again after ending the process`() {
        assertEquals(Service.START_STICKY, StartCommand.RUNNING)
    }

    @Test
    fun `a service that does not run on is not started again`() {
        assertEquals(Service.START_NOT_STICKY, StartCommand.NOT_RUNNING)
    }

    @Test
    fun `Android's restart of a connected service starts it`() {
        assertFalse(StartCommand.isUnwantedRestart(systemRestart = true, startedByUser = true))
    }

    @Test
    fun `Android's restart of a service the user stopped runs nothing`() {
        assertTrue(StartCommand.isUnwantedRestart(systemRestart = true, startedByUser = false))
    }

    @Test
    fun `a start from the app, a tile or always-on is never an unwanted restart`() {
        assertFalse(StartCommand.isUnwantedRestart(systemRestart = false, startedByUser = false))
        assertFalse(StartCommand.isUnwantedRestart(systemRestart = false, startedByUser = true))
    }
}
