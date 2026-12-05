package com.hiddify.hiddify

import com.hiddify.hiddify.tombstone.Tombstone

/**
 * A native crash's tombstone (Android 12 and later) as the text debuggerd writes to logcat, cut
 * to what finds the cause: the signal, the abort message, the crashing thread and its backtrace.
 * Registers, memory, maps, logcat and open files are not read, so they never reach a report.
 */
object TombstoneText {
    private const val MAX_FRAMES = 64

    fun format(bytes: ByteArray): String = format(Tombstone.ADAPTER.decode(bytes))

    fun format(tombstone: Tombstone): String {
        val text = StringBuilder()
        tombstone.signal_info?.let { signal ->
            text.append("signal ").append(signal.number).append(" (").append(signal.name).append(')')
                .append(", code ").append(signal.code).append(" (").append(signal.code_name).append(')')
            if (signal.has_sender) {
                text.append(", sender pid ").append(signal.sender_pid).append(" uid ").append(signal.sender_uid)
            }
            text.append(", fault addr ")
                .append(if (signal.has_fault_address) hex(signal.fault_address) else "--")
                .append('\n')
        }
        if (tombstone.abort_message.isNotEmpty()) {
            text.append("Abort message: '").append(tombstone.abort_message).append("'\n")
        }
        tombstone.causes.forEach { text.append("Cause: ").append(it.human_readable).append('\n') }
        text.append("uptime: ").append(tombstone.process_uptime).append("s\n")

        val thread = tombstone.threads[tombstone.tid]
        if (thread == null) {
            text.append("crashing thread ").append(tombstone.tid).append(": not in the tombstone\n")
            return text.toString()
        }
        text.append("thread: ").append(thread.name)
            .append(" (tid ").append(thread.id)
            .append(if (thread.id == tombstone.pid) ", main" else "").append(")\n")
        thread.backtrace_note.forEach { text.append("  NOTE: ").append(it).append('\n') }
        text.append("\nbacktrace:\n")
        thread.current_backtrace.take(MAX_FRAMES).forEachIndexed { index, frame ->
            text.append("      #").append(index.toString().padStart(2, '0'))
                .append(" pc ").append(hex(frame.rel_pc, prefix = false))
                .append("  ").append(frame.file_name)
            if (frame.file_map_offset != 0L) text.append(" (offset ").append(hex(frame.file_map_offset)).append(')')
            if (frame.function_name.isNotEmpty()) {
                text.append(" (").append(frame.function_name)
                if (frame.function_offset != 0L) text.append('+').append(frame.function_offset)
                text.append(')')
            }
            if (frame.build_id.isNotEmpty()) text.append(" (BuildId: ").append(frame.build_id).append(')')
            text.append('\n')
        }
        val more = thread.current_backtrace.size - MAX_FRAMES
        if (more > 0) text.append("      ... ").append(more).append(" more frames\n")
        return text.toString()
    }

    private fun hex(value: Long, prefix: Boolean = true): String =
        (if (prefix) "0x" else "") + java.lang.Long.toHexString(value).padStart(16, '0')
}
