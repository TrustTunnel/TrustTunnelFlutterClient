#include "include/vpn_plugin/vpn_plugin.h"

#include "platform_api.g.h"

#define VPN_PLUGIN(obj) \
  (G_TYPE_CHECK_INSTANCE_CAST((obj), vpn_plugin_get_type(), VpnPlugin))

static const char kStateEventChannelName[] = "vpn_plugin_event_channel";
static const char kQueryLogEventChannelName[] = "vpn_plugin_event_channel_query_log";

struct _VpnPlugin {
  GObject parent_instance;

  FlEventChannel* state_event_channel;
  gboolean state_listening;

  // Registered because Dart listens to it, but nothing is published yet: the
  // connection-info transport arrives with the TrustTunnel backend.
  FlEventChannel* query_log_event_channel;

  FlBinaryMessenger* messenger;
};

G_DEFINE_TYPE(VpnPlugin, vpn_plugin, g_object_get_type())

// -------- EventChannel helpers --------

static void emit_vpn_state(VpnPlugin* self, VpnPluginVpnManagerState state) {
  if (self->state_event_channel == NULL || !self->state_listening) {
    return;
  }
  g_autoptr(FlValue) event = fl_value_new_int(static_cast<int64_t>(state));
  fl_event_channel_send(self->state_event_channel, event, NULL, NULL);
}

static FlMethodErrorResponse* state_listen_cb(FlEventChannel* /*channel*/,
                                              FlValue* /*args*/,
                                              gpointer user_data) {
  VpnPlugin* self = VPN_PLUGIN(user_data);
  self->state_listening = TRUE;
  emit_vpn_state(self, VPN_PLUGIN_VPN_MANAGER_STATE_DISCONNECTED);
  return NULL;
}

static FlMethodErrorResponse* state_cancel_cb(FlEventChannel* /*channel*/,
                                              FlValue* /*args*/,
                                              gpointer user_data) {
  VPN_PLUGIN(user_data)->state_listening = FALSE;
  return NULL;
}

static FlMethodErrorResponse* query_log_listen_cb(FlEventChannel* /*channel*/,
                                                  FlValue* /*args*/,
                                                  gpointer /*user_data*/) {
  // No connection-info records are produced yet; the transport publishes them.
  return NULL;
}

static FlMethodErrorResponse* query_log_cancel_cb(FlEventChannel* /*channel*/,
                                                  FlValue* /*args*/,
                                                  gpointer /*user_data*/) {
  return NULL;
}

// -------- Temporary host API stubs --------
// The TrustTunnel Linux backend is not available yet: VPN is reported as
// unavailable and every call is a safe no-op.

// -------- IVpnManager --------

static VpnPluginIVpnManagerStartResponse* start(const gchar* /*config*/,
                                                gboolean /*fall_into_recovery*/,
                                                gpointer user_data) {
  // Dart's VpnPluginImpl.states uses .distinct(); emit CONNECTING before
  // DISCONNECTED so the stream delivers the transition and clears the spinner.
  VpnPlugin* self = VPN_PLUGIN(user_data);
  emit_vpn_state(self, VPN_PLUGIN_VPN_MANAGER_STATE_CONNECTING);
  emit_vpn_state(self, VPN_PLUGIN_VPN_MANAGER_STATE_DISCONNECTED);
  return vpn_plugin_i_vpn_manager_start_response_new_error(
      "vpn_unavailable", "Linux VPN backend is not implemented yet.", NULL);
}

static VpnPluginIVpnManagerStopResponse* stop(gpointer /*user_data*/) {
  return vpn_plugin_i_vpn_manager_stop_response_new();
}

static VpnPluginIVpnManagerUpdateConfigurationResponse* update_configuration(
    const gchar* /*config*/,
    gpointer /*user_data*/) {
  return vpn_plugin_i_vpn_manager_update_configuration_response_new();
}

static VpnPluginIVpnManagerGetCurrentStateResponse* get_current_state(
    gpointer /*user_data*/) {
  return vpn_plugin_i_vpn_manager_get_current_state_response_new(
      VPN_PLUGIN_VPN_MANAGER_STATE_DISCONNECTED);
}

static VpnPluginIVpnManagerExportLogsResponse* export_logs(gpointer /*user_data*/) {
  g_autoptr(FlValue) empty = fl_value_new_list();
  return vpn_plugin_i_vpn_manager_export_logs_response_new(empty);
}

static VpnPluginIVpnManagerClearLogsResponse* clear_logs(gpointer /*user_data*/) {
  return vpn_plugin_i_vpn_manager_clear_logs_response_new();
}

// -------- IDeepLink stubs --------

static VpnPluginIDeepLinkDecodeResponse* decode(const gchar* /*uri*/,
                                                gpointer /*user_data*/) {
  return vpn_plugin_i_deep_link_decode_response_new_error(
      "not_implemented", "Deep links are not implemented on Linux yet.", NULL);
}

static VpnPluginIDeepLinkEncodeResponse* encode(const gchar* /*endpoint_toml*/,
                                                gpointer /*user_data*/) {
  return vpn_plugin_i_deep_link_encode_response_new_error(
      "not_implemented", "Deep links are not implemented on Linux yet.", NULL);
}

// -------- ISubscription stub (async) --------

static void fetch_and_apply(
    const gchar* /*endpoint_toml*/,
    VpnPluginISubscriptionResponseHandle* response_handle,
    gpointer /*user_data*/) {
  vpn_plugin_i_subscription_respond_error_fetch_and_apply(
      response_handle, "internal_error",
      "Subscriptions are not supported on Linux yet.", NULL);
}

// -------- GObject lifecycle --------

static void vpn_plugin_dispose(GObject* object) {
  VpnPlugin* self = VPN_PLUGIN(object);

  if (self->messenger != NULL) {
    vpn_plugin_i_vpn_manager_clear_method_handlers(self->messenger, NULL);
    vpn_plugin_i_deep_link_clear_method_handlers(self->messenger, NULL);
    vpn_plugin_i_subscription_clear_method_handlers(self->messenger, NULL);
    g_clear_object(&self->messenger);
  }
  g_clear_object(&self->state_event_channel);
  g_clear_object(&self->query_log_event_channel);

  G_OBJECT_CLASS(vpn_plugin_parent_class)->dispose(object);
}

static void vpn_plugin_class_init(VpnPluginClass* klass) {
  G_OBJECT_CLASS(klass)->dispose = vpn_plugin_dispose;
}

static void vpn_plugin_init(VpnPlugin* self) {
  self->state_listening = FALSE;
}

void vpn_plugin_register_with_registrar(FlPluginRegistrar* registrar) {
  VpnPlugin* plugin = VPN_PLUGIN(g_object_new(vpn_plugin_get_type(), NULL));
  plugin->messenger =
      FL_BINARY_MESSENGER(g_object_ref(fl_plugin_registrar_get_messenger(registrar)));

  g_autoptr(FlStandardMethodCodec) method_codec = fl_standard_method_codec_new();

  plugin->state_event_channel = fl_event_channel_new(
      plugin->messenger, kStateEventChannelName, FL_METHOD_CODEC(method_codec));
  fl_event_channel_set_stream_handlers(plugin->state_event_channel, state_listen_cb,
                                       state_cancel_cb, g_object_ref(plugin),
                                       g_object_unref);

  plugin->query_log_event_channel = fl_event_channel_new(
      plugin->messenger, kQueryLogEventChannelName, FL_METHOD_CODEC(method_codec));
  fl_event_channel_set_stream_handlers(
      plugin->query_log_event_channel, query_log_listen_cb, query_log_cancel_cb,
      g_object_ref(plugin), g_object_unref);

  static const VpnPluginIVpnManagerVTable kVpnVTable = {
      start,
      stop,
      update_configuration,
      get_current_state,
      export_logs,
      clear_logs,
  };
  vpn_plugin_i_vpn_manager_set_method_handlers(
      plugin->messenger, NULL, &kVpnVTable, g_object_ref(plugin), g_object_unref);

  static const VpnPluginIDeepLinkVTable kDeepLinkVTable = {
      decode,
      encode,
  };
  vpn_plugin_i_deep_link_set_method_handlers(
      plugin->messenger, NULL, &kDeepLinkVTable, g_object_ref(plugin),
      g_object_unref);

  static const VpnPluginISubscriptionVTable kSubscriptionVTable = {
      fetch_and_apply,
  };
  vpn_plugin_i_subscription_set_method_handlers(
      plugin->messenger, NULL, &kSubscriptionVTable, g_object_ref(plugin),
      g_object_unref);

  g_object_unref(plugin);
}
