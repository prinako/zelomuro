// SPDX-License-Identifier: Apache-2.0
package online.prinako.zelomuro.probe;

import android.os.ParcelFileDescriptor;

/** Shell-identity monitor. Every method except protocolVersion accepts only the owning app. */
interface IProbeService {
    int protocolVersion();
    void attach(IBinder token);
    void configure(String config);
    String readEvents(long epoch, long afterSeq, int max);
    String readDiscreteHistory(long fromTime, int offset, int max);
    String readHistoricalOps(long sinceTime, int skip, int max);
    String footprint();
    String diagnostics();
    boolean finishRecording();
    void shutdown();
    String managePackage(String action, String packageName, long backedUpVersion, boolean keepData, boolean resetUpdates);
    String packageApks(String packageName, int uid);
    ParcelFileDescriptor openPackageApk(String packageName, int uid, int index, String token);
    String listPackages();
    String locationProviders();
    String appAccess(String packageName, int uid, String action, String permission, boolean expert);
    String ownedNetworkRules();
    String packageState(String packageName, boolean checkRunning);
    String ownedChanges();
    String capabilities(String ops);
    String packagePermissions(String packages, String permissions);
}
