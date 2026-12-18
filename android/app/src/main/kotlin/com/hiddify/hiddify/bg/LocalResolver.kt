package com.hiddify.hiddify.bg

import android.net.DnsResolver
import android.os.Build
import android.os.CancellationSignal
import android.system.ErrnoException
import androidx.annotation.RequiresApi
import com.hiddify.core.LocalDNSExchangeResult
import com.hiddify.core.LocalDNSLookupResult
import com.hiddify.core.LocalDNSTransport
import kotlinx.coroutines.CancellableContinuation
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.asExecutor
import kotlinx.coroutines.suspendCancellableCoroutine
import java.net.InetAddress
import java.net.UnknownHostException
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException

// The core runs exchange and lookup as coroutines and cancels them when its query context ends
// (for example on its DNS timeout), so an abandoned query holds no thread (issue #2607).
object LocalResolver : LocalDNSTransport {
    private const val RCODE_NXDOMAIN = 3

    override fun raw(): Boolean = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q

    override suspend fun exchange(message: ByteArray): LocalDNSExchangeResult {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            throw UnsupportedOperationException("raw DNS exchange needs Android 10")
        }
        val defaultNetwork = DefaultNetworkMonitor.require()
        return query(
            onAnswer = { answer: ByteArray, rcode -> LocalDNSExchangeResult(answer, rcode, 0) },
            onErrno = { errno -> LocalDNSExchangeResult(ByteArray(0), 0, errno) },
        ) { signal, callback ->
            DnsResolver.getInstance().rawQuery(
                defaultNetwork,
                message,
                DnsResolver.FLAG_NO_RETRY,
                Dispatchers.IO.asExecutor(),
                signal,
                callback,
            )
        }
    }

    override suspend fun lookup(network: String, domain: String): LocalDNSLookupResult {
        val defaultNetwork = DefaultNetworkMonitor.require()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            val answer =
                try {
                    defaultNetwork.getAllByName(domain)
                } catch (e: UnknownHostException) {
                    return LocalDNSLookupResult(emptyList(), RCODE_NXDOMAIN, 0)
                }
            return LocalDNSLookupResult(answer.mapNotNull { it.hostAddress }, 0, 0)
        }
        val type =
            when {
                network.endsWith("4") -> DnsResolver.TYPE_A
                network.endsWith("6") -> DnsResolver.TYPE_AAAA
                else -> null
            }
        return query(
            onAnswer = { answer: Collection<InetAddress>, rcode ->
                LocalDNSLookupResult(answer.mapNotNull { it.hostAddress }, rcode, 0)
            },
            onErrno = { errno -> LocalDNSLookupResult(emptyList(), 0, errno) },
        ) { signal, callback ->
            if (type != null) {
                DnsResolver.getInstance().query(
                    defaultNetwork, domain, type, DnsResolver.FLAG_NO_RETRY,
                    Dispatchers.IO.asExecutor(), signal, callback,
                )
            } else {
                DnsResolver.getInstance().query(
                    defaultNetwork, domain, DnsResolver.FLAG_NO_RETRY,
                    Dispatchers.IO.asExecutor(), signal, callback,
                )
            }
        }
    }

    // DnsResolver never calls back for a query cancelled through its CancellationSignal, so the
    // signal is fired from the coroutine's cancellation, which also ends the wait.
    @RequiresApi(Build.VERSION_CODES.Q)
    private suspend fun <T : Any, R> query(
        onAnswer: (T, Int) -> R,
        onErrno: (Int) -> R,
        start: (CancellationSignal, DnsResolver.Callback<T>) -> Unit,
    ): R = suspendCancellableCoroutine { continuation ->
        val signal = CancellationSignal()
        continuation.invokeOnCancellation { signal.cancel() }
        start(signal, callback(continuation, onAnswer, onErrno))
    }

    @RequiresApi(Build.VERSION_CODES.Q)
    private fun <T : Any, R> callback(
        continuation: CancellableContinuation<R>,
        onAnswer: (T, Int) -> R,
        onErrno: (Int) -> R,
    ) = object : DnsResolver.Callback<T> {
        override fun onAnswer(answer: T, rcode: Int) {
            continuation.resume(onAnswer(answer, rcode))
        }

        override fun onError(error: DnsResolver.DnsException) {
            val cause = error.cause
            if (cause is ErrnoException) {
                continuation.resume(onErrno(cause.errno))
            } else {
                continuation.resumeWithException(error)
            }
        }
    }
}
