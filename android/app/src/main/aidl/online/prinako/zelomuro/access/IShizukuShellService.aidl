// SPDX-License-Identifier: Apache-2.0
package online.prinako.zelomuro.access;

import online.prinako.zelomuro.access.ShizukuCommandResult;

/** Short-lived Shizuku UserService running as shell (uid 2000) or root (uid 0). */
interface IShizukuShellService {
    void destroy() = 16777114;
    int getUid() = 1;
    const int ERROR_IDENTITY = 1;
    const int ERROR_TIMEOUT = 2;
    const int ERROR_EXECUTE = 3;

    ShizukuCommandResult execute(String command, long timeoutMs) = 2;
}
