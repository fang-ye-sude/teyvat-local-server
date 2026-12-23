package emu.grasscutter.utils;

import emu.grasscutter.server.game.GameSession;
import emu.grasscutter.server.packet.send.PacketWindSeedClientNotify;

/**
 * The login Lua shell used to rewrite the bottom-right UID label.
 *
 * <p>This build keeps the client's native watermark text: no shell is produced, so the client
 * shows its own "UID: &lt;number&gt;" label. The previous rebranding chunk has been removed.
 */
public class LuaShell {

    /** Called once from main during startup. Kept for call-site compatibility. */
    public static void addLoginLuaShell() {
        // Nothing to prepare: the native UID label is shown as-is.
    }

    public static void getLoginLuaShell() {
        // No-op: no shell is stamped.
    }

    public static void sendLuaShell(GameSession session, byte[] shell) {
        if (shell != null && shell.length > 0) {
            session.send(new PacketWindSeedClientNotify(shell));
        }
    }

    public static void sendLoginLuaShell(GameSession session) {
        // No-op: nothing to send.
    }

    /** Returns the shell currently in use; always {@code null} (native UID label is kept). */
    public static byte[] getLuaShell() {
        return null;
    }

    /** Kept for callers that stamp the game version into a shell; no shell exists any more. */
    public static void updateLuaShellWithGameVersion(String gameVersion) {
        // No-op.
    }
}
