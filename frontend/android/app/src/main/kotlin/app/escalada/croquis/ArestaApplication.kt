// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

package app.escalada.croquis

import android.app.Application
import android.content.Context
import app.escalada.croquis.rede.FabricaConexaoHttpsOkHttp

/**
 * Classe [Application] do Aresta Climb no Android.
 *
 * Instala a fábrica global HTTPS baseada em OkHttp 5 ([FabricaConexaoHttpsOkHttp]) ainda em
 * [attachBaseContext], garantindo que o Happy Eyeballs (`fastFallback = true`) e os timeouts
 * defensivos estejam ativos antes da criação de qualquer `ContentProvider` (`FirebaseInitProvider`,
 * `SentryInitProvider`, `WorkManager`), `Activity` ou `BroadcastReceiver`.
 */
class ArestaApplication : Application() {
    override fun attachBaseContext(base: Context) {
        super.attachBaseContext(base)
        FabricaConexaoHttpsOkHttp.instalarGlobalmente()
    }
}
