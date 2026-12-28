import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../theme.dart';
import '../ui/components.dart';
import '../ui/responsive.dart';
import 'game_screen.dart';
import '../services/db_service.dart';
import '../services/nearby_permissions.dart';
import '../services/p2p_service.dart';
import '../utils/opponent_match.dart';
import '../widgets/nearby_permission_sheet.dart';

class ConnectionScreen extends StatefulWidget {
  final bool isHost;
  final bool isResume;
  final Map<String, dynamic>? resumeGame;
  final String? targetOpponent;
  final bool targetOpponentIsPlaceholder;

  const ConnectionScreen({
    super.key,
    required this.isHost,
    this.isResume = false,
    this.resumeGame,
    this.targetOpponent,
    this.targetOpponentIsPlaceholder = false,
  });

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen>
    with WidgetsBindingObserver {
  final P2PService _p2p = P2PService();
  final Map<String, String> _discoveredDevices = {};
  bool _isProcessing = false;
  bool _enteredGame = false;
  bool _isRequestDialogOpen = false;
  String? _requestDialogEndpoint;
  Route<dynamic>? _requestDialogRoute;

  /// What stops Nearby from starting; null once everything is ready.
  _Blocker? _blocker;
  bool _preparing = false;
  bool _wasInBackground = false;

  /// A saved match goes on under the name the opponent knows it by.
  String? get _username =>
      widget.resumeGame?['myName'] as String? ?? DBService.getUsername();

  String _localizedError(AppLocalizations l10n) => switch (_p2p.error) {
        P2PError.permissionCheckFailed => l10n.errorPermissionCheckFailed,
        P2PError.advertisingFailed => l10n.errorAdvertisingFailed,
        P2PError.discoveryFailed => l10n.errorDiscoveryFailed,
        P2PError.connectionRequestNotStarted =>
          l10n.errorConnectionRequestNotStarted,
        P2PError.connectionRequestFailed => l10n.errorConnectionRequestFailed,
        P2PError.acceptConnectionFailed => l10n.errorAcceptConnectionFailed,
        P2PError.connectionRejectedOrDropped =>
          l10n.errorConnectionRejectedOrDropped,
        null => l10n.statusError,
      };

  bool _matchesResumeOpponent(String name) {
    return matchesOpponent(widget.targetOpponent, name,
        isPlaceholder: widget.targetOpponentIsPlaceholder);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initP2P();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _wasInBackground = true;
    if (state != AppLifecycleState.resumed) return;
    final wasInBackground = _wasInBackground;
    _wasInBackground = false;
    if (_blocker != null) {
      // Back from Settings / the Bluetooth dialog: continue if it is fixed now.
      _prepareAndStart(interactive: false);
    } else if (wasInBackground &&
        !_preparing &&
        !_isRequestDialogOpen &&
        !_enteredGame &&
        (_p2p.state == P2PState.advertising ||
            _p2p.state == P2PState.discovering)) {
      // iOS closes a suspended app's sockets and Nearby never reopens them.
      _retryStart(interactive: false);
    }
  }

  /// Permission (explained once in a sheet), then Bluetooth, then hosting or
  /// discovery. Anything missing shows a fix-it view.
  /// With [interactive] false it only re-checks and never prompts.
  Future<void> _prepareAndStart({
    bool explainFirst = false,
    bool interactive = true,
  }) async {
    if (_preparing) return;
    _preparing = true;
    try {
      final blocker = await _resolveBlocker(explainFirst, interactive);
      if (!mounted || !_p2p.ownsCallbacks(this) || _enteredGame) return;
      if (blocker == null && _blocker == null && _p2p.state != P2PState.idle) {
        return; // already running
      }
      setState(() => _blocker = blocker);
      if (blocker != null) return;

      final username =
          _username ?? AppLocalizations.of(context)!.playerFallbackName;
      if (widget.isHost) {
        await _p2p.startHosting(username);
      } else {
        await _p2p.startDiscovering(username);
      }
    } finally {
      _preparing = false;
    }
  }

  Future<_Blocker?> _resolveBlocker(bool explainFirst, bool interactive) async {
    var access = await NearbyPermissions.check();
    if (access != NearbyAccess.granted && interactive) {
      if (explainFirst) {
        if (!mounted) return null;
        if (!await showNearbyPermissionSheet(context)) {
          return _Blocker.permission;
        }
      }
      access = await NearbyPermissions.request();
    }
    switch (access) {
      case NearbyAccess.denied:
        return _Blocker.permission;
      case NearbyAccess.blocked:
        return _Blocker.permissionBlocked;
      case NearbyAccess.granted:
        break;
    }

    if (!await NearbyPermissions.isBluetoothOn()) {
      if (!interactive || !await NearbyPermissions.requestBluetooth()) {
        return _Blocker.bluetooth;
      }
    }
    return null;
  }

  void _onBlockerAction() {
    switch (_blocker) {
      case _Blocker.permissionBlocked:
        NearbyPermissions.openSettings();
      case _Blocker.permission || _Blocker.bluetooth || null:
        _prepareAndStart();
    }
  }

  Future<void> _initP2P() async {
    if (_p2p.state != P2PState.idle) _p2p.stopAll();
    _p2p.claimCallbacks(this);
    _p2p.onStateChanged = (state) {
      if (!mounted) return;
      setState(() {
        if (state == P2PState.error || state == P2PState.disconnected) {
          _isProcessing = false;
        }
      });
      // Most Nearby failures are Bluetooth or a permission being
      // switched off; show the matching fix instead of a raw error.
      if (state == P2PState.error) _showBlockerIfAny();
    };

    _p2p.onConnectionFailed = (endpointId) {
      if (!mounted) return;
      if (widget.isHost) {
        // The joiner gave up or the link dropped mid-handshake. Close the
        // stale accept dialog; the host keeps advertising.
        if (_isRequestDialogOpen && _requestDialogEndpoint == endpointId) {
          _closeRequestDialog();
        }
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            AppLocalizations.of(context)!.errorConnectionRejectedOrDropped),
      ));
      _isProcessing = false;
      // Search again right away so the list stays fresh.
      Future<void>.delayed(const Duration(milliseconds: 600), () {
        if (mounted && !_enteredGame && _p2p.ownsCallbacks(this)) _retryStart();
      });
    };

    _p2p.onDeviceFound = (id, name) {
      if (!mounted) return;
      if (widget.isResume && !_matchesResumeOpponent(name)) return;
      setState(() => _discoveredDevices[id] = name);
      if (widget.isResume && !widget.isHost && _matchesResumeOpponent(name)) {
        _connectTo(id);
      }
    };

    _p2p.onDeviceLost = (id) {
      if (!mounted) return;
      setState(() => _discoveredDevices.remove(id));
    };

    _p2p.onConnectionRequested = (id, name) {
      if (!mounted) return;
      // The host never discovers the guest, so this is the only place to get
      // the name from.
      _discoveredDevices[id] = name;
      if (widget.isResume) {
        if (_matchesResumeOpponent(name)) {
          _p2p.acceptConnection(id);
        } else {
          _p2p.rejectConnection(id);
        }
      } else if (widget.isHost && _p2p.state == P2PState.connecting) {
        _p2p.rejectConnection(id); // Someone else is already joining.
      } else if (widget.isHost) {
        _showConnectionRequestDialog(id, name);
      } else {
        _p2p.acceptConnection(id);
      }
    };

    _p2p.onConnectionAccepted = (id, name) {
      if (mounted && !_enteredGame) {
        _enteredGame = true;
        final opponentName = name.isNotEmpty
            ? name
            : (widget.targetOpponent ??
                AppLocalizations.of(context)!.opponentFallbackName);
        final isPlaceholder = name.isEmpty &&
            (widget.targetOpponent == null ||
                widget.targetOpponentIsPlaceholder);
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => Theme(
              data: AppTheme.gameTableTheme,
              child: GameScreen(
                isHost: widget.isHost,
                opponentName: opponentName,
                opponentNameIsPlaceholder: isPlaceholder,
                isResume: widget.isResume,
                resumeGame: widget.resumeGame,
              ),
            ),
          ),
        );
      }
    };

    // Let the route transition finish before the sheet slides up.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (mounted) await _prepareAndStart(explainFirst: true);
  }

  Future<void> _showBlockerIfAny() async {
    if (_preparing) return;
    final blocker = await _resolveBlocker(false, false);
    if (mounted && blocker != null) setState(() => _blocker = blocker);
  }

  /// A button and a failed handshake can both close the dialog in the same
  /// frame. A second pop would close this screen.
  void _closeRequestDialog() {
    final route = _requestDialogRoute;
    if (!_isRequestDialogOpen || route == null) return;
    _isRequestDialogOpen = false;
    _requestDialogEndpoint = null;
    _requestDialogRoute = null;
    if (route.isCurrent) {
      route.navigator?.pop();
    } else if (route.isActive) {
      route.navigator?.removeRoute(route);
    }
  }

  void _showConnectionRequestDialog(String endpointId, String endpointName) {
    if (_isRequestDialogOpen) {
      // One request at a time. Unanswered, the second guest would hang until
      // it times out.
      _p2p.rejectConnection(endpointId);
      return;
    }
    _isRequestDialogOpen = true;
    _requestDialogEndpoint = endpointId;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        _requestDialogRoute = ModalRoute.of(dialogContext);
        final l10n = AppLocalizations.of(dialogContext)!;
        return AlertDialog(
          title: Text(l10n.connectionRequestTitle),
          content: Text(l10n.connectionRequestMessage(endpointName)),
          actions: [
            TextButton(
              onPressed: () {
                if (_requestDialogEndpoint != endpointId) return;
                _p2p.rejectConnection(endpointId);
                _closeRequestDialog();
              },
              child: Text(l10n.reject),
            ),
            FilledButton(
              onPressed: () {
                if (_requestDialogEndpoint != endpointId) return;
                _p2p.acceptConnection(endpointId);
                _closeRequestDialog();
              },
              child: Text(l10n.accept),
            ),
          ],
        );
      },
    ).whenComplete(() {
      if (_requestDialogEndpoint == endpointId) {
        _isRequestDialogOpen = false;
        _requestDialogEndpoint = null;
        _requestDialogRoute = null;
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (!_enteredGame && _p2p.ownsCallbacks(this)) {
      _p2p.stopAll();
    }
    super.dispose();
  }

  Future<void> _connectTo(String endpointId) async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
    final username =
        _username ?? AppLocalizations.of(context)!.playerFallbackName;
    final requested = await _p2p.requestConnection(username, endpointId);
    if (!requested && mounted) setState(() => _isProcessing = false);
  }

  Future<void> _retryStart({bool interactive = true}) async {
    if (_isProcessing) return;
    final blocker = await _resolveBlocker(false, interactive);
    if (!mounted || _enteredGame || !_p2p.ownsCallbacks(this)) return;
    if (blocker != null) {
      setState(() => _blocker = blocker);
      return;
    }
    setState(() => _discoveredDevices.clear());
    final username =
        _username ?? AppLocalizations.of(context)!.playerFallbackName;
    await _p2p.restart(username: username, isHost: widget.isHost);
  }

  /// Radar above the device list on phones; side by side on wide screens.
  Widget _responsiveBody({required bool wide, required List<Widget> children}) {
    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
    }
    return ContentWidth(maxWidth: 600, child: Column(children: children));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    final statusText = _p2p.state == P2PState.error
        ? _localizedError(l10n)
        : switch (_p2p.state) {
            P2PState.idle => l10n.statusInitializing,
            P2PState.advertising => l10n.statusWaitingForOpponent,
            P2PState.discovering => l10n.statusSearchingDevices,
            P2PState.connecting => l10n.statusConnecting,
            P2PState.connected => l10n.statusConnected,
            P2PState.disconnected => l10n.statusDisconnected,
            P2PState.error => l10n.statusError,
            P2PState.reconnecting => l10n.statusReconnecting,
          };

    final statusColor = switch (_p2p.state) {
      P2PState.connected => AppTheme.statusWin,
      P2PState.error || P2PState.disconnected => scheme.error,
      P2PState.connecting || P2PState.reconnecting => AppTheme.statusWarn,
      _ => AppTheme.statusInfo,
    };

    return Scaffold(
      appBar: AppBar(
          title:
              Text(widget.isHost ? l10n.appBarHosting : l10n.appBarSearching)),
      body: _blocker != null
          ? _BlockerView(blocker: _blocker!, onAction: _onBlockerAction)
          : _responsiveBody(
              wide: Responsive.isTwoPane(context) && !widget.isHost,
              children: [
                Expanded(
                  flex: 5,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        PulseRadar(
                          size: 190,
                          color: statusColor,
                          child: switch (_p2p.state) {
                            P2PState.connected => const Icon(Icons.check_circle,
                                size: 42, color: AppTheme.statusWin),
                            P2PState.error ||
                            P2PState.disconnected =>
                              const Icon(Icons.error_outline,
                                  size: 38, color: AppTheme.statusLoss),
                            P2PState.connecting => const PulseDot(
                                color: AppTheme.statusWarn, size: 13),
                            _ => null,
                          },
                        ),
                        const SizedBox(height: 24),
                        Text(
                          statusText,
                          textAlign: TextAlign.center,
                          style:
                              Theme.of(context).textTheme.titleLarge!.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: scheme.onSurface,
                                  ),
                        ),
                        const SizedBox(height: 8),
                        if (widget.isHost &&
                            _p2p.state == P2PState.advertising) ...[
                          Card(
                            margin: const EdgeInsets.symmetric(horizontal: 32),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    l10n.callSignLabel,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall!
                                        .copyWith(
                                            color: scheme.onSurfaceVariant),
                                  ),
                                  Text(
                                    _username ?? l10n.playerFallbackName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium!
                                        .copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: scheme.primary,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.shareYourNameHint,
                            style:
                                Theme.of(context).textTheme.bodySmall!.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                          ),
                        ],
                        if (_p2p.state == P2PState.error) ...[
                          const SizedBox(height: 16),
                          FilledButton.tonalIcon(
                            onPressed: _retryStart,
                            icon: const Icon(Icons.refresh, size: 19),
                            label: Text(l10n.retry),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (!widget.isHost)
                  Expanded(
                    flex: 4,
                    child: _discoveredDevices.isEmpty
                        ? (_p2p.state == P2PState.discovering
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.bluetooth_searching,
                                        size: 34,
                                        color: scheme.onSurfaceVariant),
                                    const SizedBox(height: 12),
                                    Text(
                                      l10n.noNearbyDevices,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall!
                                          .copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                    const SizedBox(height: 8),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 48),
                                      child: Text(
                                        l10n.ensureOpponentOpenedApp,
                                        textAlign: TextAlign.center,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall!
                                            .copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : const SizedBox.shrink())
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            itemCount: _discoveredDevices.length,
                            itemBuilder: (context, index) {
                              final id =
                                  _discoveredDevices.keys.elementAt(index);
                              final name = _discoveredDevices[id]!;
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 20,
                                        backgroundColor:
                                            scheme.secondaryContainer,
                                        child: Icon(Icons.phone_android,
                                            size: 20,
                                            color: scheme.onSecondaryContainer),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium!
                                              .copyWith(
                                                  fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      FilledButton.tonal(
                                        onPressed: _isProcessing
                                            ? null
                                            : () => _connectTo(id),
                                        style: FilledButton.styleFrom(
                                          minimumSize: const Size(0, 40),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 16),
                                        ),
                                        child: Text(l10n.connectButton),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
              ],
            ),
    );
  }
}

enum _Blocker { permission, permissionBlocked, bluetooth }

class _BlockerView extends StatelessWidget {
  const _BlockerView({required this.blocker, required this.onAction});

  final _Blocker blocker;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final (icon, title, body, actionIcon, action) = switch (blocker) {
      _Blocker.permission => (
          Icons.bluetooth_searching,
          l10n.permNeededTitle,
          l10n.permNeededBody,
          Icons.check,
          l10n.permAllow,
        ),
      _Blocker.permissionBlocked => (
          Icons.block,
          l10n.permBlockedTitle,
          l10n.permBlockedBody,
          Icons.settings_outlined,
          l10n.permOpenSettings,
        ),
      _Blocker.bluetooth => (
          Icons.bluetooth_disabled,
          l10n.bluetoothOffTitle,
          l10n.bluetoothOffBody,
          Icons.bluetooth,
          l10n.bluetoothTurnOn,
        ),
    };

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: scheme.secondaryContainer,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(icon, size: 34, color: scheme.onSecondaryContainer),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              textAlign: TextAlign.center,
              style: text.titleLarge!.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: text.bodyMedium!.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onAction,
              icon: Icon(actionIcon, size: 19),
              label: Text(action),
            ),
          ],
        ),
      ),
    );
  }
}
