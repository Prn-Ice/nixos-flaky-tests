{ gnomeExtensions }:
# 1. Ignore playerctld in GSConnect's MPRIS manager to prevent a D-Bus
#    re-entrancy deadlock when playerctld proxies GSConnect's own player.
# 2. Tolerate Gio.TlsError.EOF in LAN download() when peers (e.g. KDE Connect
#    macOS) close the TLS socket without sending a close_notify alert.
gnomeExtensions.gsconnect.overrideAttrs (old: {
  postInstall = (old.postInstall or "") + ''
    substituteInPlace "$out/share/gnome-shell/extensions/gsconnect@andyholmes.github.io/service/components/mpris.js" \
      --replace-fail "if (!name.includes('GSConnect'))" "if (!name.includes('GSConnect') && name !== 'org.mpris.MediaPlayer2.playerctld')" \
      --replace-fail "if (name.includes('GSConnect'))" "if (name.includes('GSConnect') || name === 'org.mpris.MediaPlayer2.playerctld')"

    substituteInPlace "$out/share/gnome-shell/extensions/gsconnect@andyholmes.github.io/service/backends/lan.js" \
      --replace-fail \
        "const transferredSize = await target.splice_async(
                connection.input_stream,
                (Gio.OutputStreamSpliceFlags.CLOSE_SOURCE |
                 Gio.OutputStreamSpliceFlags.CLOSE_TARGET),
                GLib.PRIORITY_DEFAULT, cancellable);" \
        "let transferredSize;
            try {
                transferredSize = await target.splice_async(
                    connection.input_stream,
                    Gio.OutputStreamSpliceFlags.NONE,
                    GLib.PRIORITY_DEFAULT, cancellable);
            } catch (e) {
                if (!e.matches(Gio.TlsError, Gio.TlsError.EOF))
                    throw e;

                if (typeof target.tell === 'function')
                    transferredSize = target.tell();
                else if (typeof target.get_data_size === 'function')
                    transferredSize = target.get_data_size();
                else
                    transferredSize = packet.payloadSize;
            } finally {
                connection.input_stream.close_async(GLib.PRIORITY_DEFAULT, null, null);
                try {
                    target.close(null);
                } catch {}
            }"
  '';
})
