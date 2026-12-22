package com.hiddify.hiddify

import java.io.ByteArrayInputStream
import java.io.InputStream
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test

class AppCrashRecorderTest {
    @Test
    fun `an ANR trace is read only up to what is kept`() {
        var read = 0
        // a stream that counts what was taken from it, as a multi-megabyte trace would
        val stream = object : InputStream() {
            override fun read(): Int = if (read++ < 1_000_000) 'x'.code else -1
        }
        val bytes = AppCrashRecorder.readAtMost(stream, 1000)
        assertEquals(1000, bytes.size)
        assertEquals(1000, read)
    }

    @Test
    fun `a short trace is read whole`() {
        val text = "main thread stack".toByteArray()
        assertArrayEquals(text, AppCrashRecorder.readAtMost(ByteArrayInputStream(text), 1000))
    }
}
