package com.hiddify.hiddify

import com.google.protobuf.ByteString
import com.google.protobuf.CodedOutputStream
import java.io.ByteArrayOutputStream
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The tombstone is written field by field with Android's field numbers, including fields the
 * trimmed tombstone.proto leaves out, as debuggerd writes it.
 */
class TombstoneTextTest {
    private fun message(write: CodedOutputStream.() -> Unit): ByteString {
        val bytes = ByteArrayOutputStream()
        CodedOutputStream.newInstance(bytes).apply { write(); flush() }
        return ByteString.copyFrom(bytes.toByteArray())
    }

    private fun frame(relPc: Long, function: String, offset: Long, file: String, buildId: String) = message {
        writeUInt64(1, relPc)
        writeUInt64(2, relPc + 0x7000000000) // pc
        writeUInt64(3, 0x7fff0000) // sp
        writeString(4, function)
        writeUInt64(5, offset)
        writeString(6, file)
        writeString(8, buildId)
    }

    private fun thread(id: Int, name: String, frames: List<ByteString>) = message {
        writeInt32(1, id)
        writeString(2, name)
        writeBytes(3, message { writeString(1, "x0"); writeUInt64(2, 0x1234) }) // a register
        frames.forEach { writeBytes(4, it) }
        writeBytes(5, message { writeString(1, "x0"); writeBytes(4, ByteString.copyFromUtf8("SECRET-MEMORY")) })
    }

    private fun threadEntry(tid: Int, thread: ByteString) = message {
        writeUInt32(1, tid)
        writeBytes(2, thread)
    }

    private fun tombstone(abort: String = "", crashingTid: Int = 4321, frames: Int = 2): ByteArray {
        val backtrace = (0 until frames).map {
            if (it == 0) frame(0x1d2c4, "art::Thread::Abort()", 36, "/apex/com.android.art/lib64/libart.so", "abc123")
            else frame(0x5f00 + it.toLong(), "", 0, "/data/app/~~x/app.hiddify.com-y/lib/arm64/libflutter.so", "f1u7")
        }
        return message {
            writeEnum(1, 1) // arch: ARM64
            writeString(2, "google/sdk_gphone64_arm64/emu64a:16/BP2A.250605.031.A3/1:user/release-keys")
            writeUInt32(5, 1234) // pid
            writeUInt32(6, crashingTid)
            writeUInt32(7, 10123) // uid
            writeString(9, "app.hiddify.com") // command line
            writeBytes(10, message {
                writeInt32(1, 5); writeString(2, "SIGTRAP"); writeInt32(3, 1); writeString(4, "TRAP_BRKPT")
                writeBool(8, true); writeUInt64(9, 0x7b2c3d4e5fL)
            })
            if (abort.isNotEmpty()) writeString(14, abort)
            writeBytes(15, message { writeString(1, "null pointer dereference") })
            writeBytes(16, threadEntry(1234, thread(1234, "app.hiddify.com", listOf(frame(1, "main", 0, "/system/bin/app_process64", "")))))
            writeBytes(16, threadEntry(4321, thread(4321, "1.ui", backtrace)))
            writeBytes(17, message { writeString(7, "/data/app/SECRET-MAPPING.so") }) // a memory mapping
            writeBytes(18, message { writeString(1, "main"); writeBytes(2, message { writeString(6, "SECRET-LOGCAT") }) })
            writeUInt32(20, 93) // process uptime
        }.toByteArray()
    }

    @Test
    fun formatsTheSignalAndTheCrashingThread() {
        val text = TombstoneText.format(tombstone(abort = "Check failed: x"))
        assertEquals(
            """
            signal 5 (SIGTRAP), code 1 (TRAP_BRKPT), fault addr 0x0000007b2c3d4e5f
            Abort message: 'Check failed: x'
            Cause: null pointer dereference
            uptime: 93s
            thread: 1.ui (tid 4321)

            backtrace:
                  #00 pc 000000000001d2c4  /apex/com.android.art/lib64/libart.so (art::Thread::Abort()+36) (BuildId: abc123)
                  #01 pc 0000000000005f01  /data/app/~~x/app.hiddify.com-y/lib/arm64/libflutter.so (BuildId: f1u7)

            """.trimIndent(),
            text,
        )
    }

    @Test
    fun leavesOutMemoryMapsAndLogcat() {
        val text = TombstoneText.format(tombstone())
        assertFalse(text, text.contains("SECRET"))
        assertFalse(text, text.contains("Abort message"))
        assertFalse(text, text.contains("app_process64")) // other threads
    }

    @Test
    fun capsTheBacktrace() {
        val text = TombstoneText.format(tombstone(frames = 70))
        assertTrue(text, text.contains("#63 pc"))
        assertFalse(text, text.contains("#64 pc"))
        assertTrue(text, text.contains("... 6 more frames"))
    }

    @Test
    fun saysWhenTheCrashingThreadIsMissing() {
        val text = TombstoneText.format(tombstone(crashingTid = 99))
        assertTrue(text, text.contains("crashing thread 99: not in the tombstone"))
    }
}
