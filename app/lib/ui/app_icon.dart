import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../config.dart' show newLookEnabled;

// BACKLOG-UI (16 Nov 2026, esthetiek §1.3 "twee families"): one icon
// family. The app drew Material Icons (outlined and filled mixed) and,
// for the appliances, Material Symbols. With kNewLook (off for 1.0) every
// icon of the app is drawn from Material Symbols Outlined at weight 400:
// outlined everywhere, filled only where the fill IS the information
// (a done mark, a chosen radio button, a battery's level). The euro sign
// beside prices becomes a price tag: the app also shows kroner, francs,
// złoty and pounds (§1.3, "euro-icoon").
//
// Without the flag nothing changes: [AppIcon] draws exactly the [Icon] it
// was given. Icons drawn inside Flutter's own widgets (the arrow of an
// ExpansionTile or a DropdownMenu, the pickers) stay Flutter's: the same
// chevron in both fonts.

/// The Material Symbols glyph for a Material icon, and its fill (0 or 1).
/// An icon without an entry (already a Symbol, e.g. the appliances) is
/// drawn as given.
final Map<IconData, (IconData, double)> symbolFor = {
  Icons.ac_unit: (Symbols.ac_unit, 0),
  Icons.accessibility_new: (Symbols.accessibility_new, 0),
  Icons.add: (Symbols.add, 0),
  Icons.add_circle_outline: (Symbols.add_circle, 0),
  Icons.add_home_outlined: (Symbols.add_home, 0),
  Icons.arrow_drop_down: (Symbols.arrow_drop_down, 0),
  Icons.arrow_drop_up: (Symbols.arrow_drop_up, 0),
  Icons.auto_awesome_outlined: (Symbols.auto_awesome, 0),
  Icons.autorenew: (Symbols.autorenew, 0),
  Icons.backup_outlined: (Symbols.backup, 0),
  // A battery's level is its fill.
  Icons.battery_alert: (Symbols.battery_alert, 1),
  Icons.battery_alert_outlined: (Symbols.battery_alert, 0),
  Icons.battery_charging_full: (Symbols.battery_charging_full, 1),
  Icons.battery_charging_full_outlined: (Symbols.battery_charging_full, 0),
  Icons.battery_full: (Symbols.battery_full, 1),
  Icons.battery_5_bar: (Symbols.battery_5_bar, 1),
  Icons.battery_std: (Symbols.battery_std, 1),
  Icons.battery_std_outlined: (Symbols.battery_std, 0),
  Icons.bedtime_outlined: (Symbols.bedtime, 0),
  Icons.bolt: (Symbols.bolt, 0),
  Icons.calculate_outlined: (Symbols.calculate, 0),
  Icons.calendar_month_outlined: (Symbols.calendar_month, 0),
  Icons.calendar_view_week_outlined: (Symbols.calendar_view_week, 0),
  Icons.call_split: (Symbols.call_split, 0),
  Icons.campaign_outlined: (Symbols.campaign, 0),
  Icons.chat_bubble_outline: (Symbols.chat_bubble, 0),
  Icons.check: (Symbols.check, 0),
  // A chosen box on a chip ([ChoiceMark]): filled once chosen.
  Icons.check_box: (Symbols.check_box, 1),
  Icons.check_box_outline_blank: (Symbols.check_box_outline_blank, 0),
  // A done mark: filled, as before.
  Icons.check_circle: (Symbols.check_circle, 1),
  Icons.check_circle_outline: (Symbols.check_circle, 0),
  Icons.sticky_note_2_outlined: (Symbols.sticky_note_2, 0),
  Icons.handyman_outlined: (Symbols.handyman, 0),
  Icons.chevron_left: (Symbols.chevron_left, 0),
  Icons.chevron_right: (Symbols.chevron_right, 0),
  Icons.close: (Symbols.close, 0),
  Icons.clear: (Symbols.close, 0),
  Icons.cloud: (Symbols.cloud, 0),
  Icons.cloud_off: (Symbols.cloud_off, 0),
  Icons.cloud_outlined: (Symbols.cloud, 0),
  Icons.compare_arrows: (Symbols.compare_arrows, 0),
  Icons.content_paste: (Symbols.content_paste, 0),
  Icons.copy: (Symbols.content_copy, 0),
  Icons.delete_outline: (Symbols.delete, 0),
  Icons.description_outlined: (Symbols.description, 0),
  Icons.devices_outlined: (Symbols.devices, 0),
  Icons.do_not_disturb_on_outlined: (Symbols.do_not_disturb_on, 0),
  Icons.done_all: (Symbols.done_all, 0),
  Icons.download_outlined: (Symbols.download, 0),
  Icons.edit_note: (Symbols.edit_note, 0),
  Icons.edit_outlined: (Symbols.edit, 0),
  Icons.electric_car_outlined: (Symbols.electric_car, 0),
  Icons.electric_meter_outlined: (Symbols.electric_meter, 0),
  Icons.electrical_services: (Symbols.electrical_services, 0),
  Icons.electrical_services_outlined: (Symbols.electrical_services, 0),
  Icons.error_outline: (Symbols.error, 0),
  // The price: a tag, in every currency (was the euro sign).
  Icons.euro_outlined: (Symbols.sell, 0),
  Icons.ev_station_outlined: (Symbols.ev_station, 0),
  Icons.event_available: (Symbols.event_available, 0),
  Icons.event_busy: (Symbols.event_busy, 0),
  Icons.event_outlined: (Symbols.event, 0),
  Icons.expand_less: (Symbols.expand_less, 0),
  Icons.expand_more: (Symbols.expand_more, 0),
  Icons.fact_check_outlined: (Symbols.fact_check, 0),
  Icons.file_open_outlined: (Symbols.file_open, 0),
  Icons.folder_open_outlined: (Symbols.folder_open, 0),
  Icons.gavel_outlined: (Symbols.gavel, 0),
  Icons.gpp_maybe: (Symbols.gpp_maybe, 0),
  Icons.gpp_bad: (Symbols.gpp_bad, 0),
  Icons.group_add_outlined: (Symbols.group_add, 0),
  Icons.group_outlined: (Symbols.group, 0),
  Icons.help_outline: (Symbols.help, 0),
  Icons.history: (Symbols.history, 0),
  Icons.home_outlined: (Symbols.home, 0),
  Icons.home_work_outlined: (Symbols.home_work, 0),
  Icons.hourglass_bottom_outlined: (Symbols.hourglass_bottom, 0),
  Icons.hourglass_top_outlined: (Symbols.hourglass_top, 0),
  Icons.house_outlined: (Symbols.house, 0),
  Icons.info_outline: (Symbols.info, 0),
  Icons.insights_outlined: (Symbols.insights, 0),
  Icons.ios_share: (Symbols.ios_share, 0),
  Icons.key_outlined: (Symbols.key, 0),
  Icons.keyboard_arrow_down: (Symbols.keyboard_arrow_down, 0),
  Icons.language: (Symbols.language, 0),
  Icons.lightbulb_outline: (Symbols.lightbulb, 0),
  Icons.link_off: (Symbols.link_off, 0),
  Icons.local_laundry_service_outlined: (Symbols.local_laundry_service, 0),
  Icons.lock_outline: (Symbols.lock, 0),
  Icons.luggage_outlined: (Symbols.luggage, 0),
  Icons.mail_outline: (Symbols.mail, 0),
  Icons.menu_book_outlined: (Symbols.menu_book, 0),
  Icons.more_horiz: (Symbols.more_horiz, 0),
  Icons.more_time: (Symbols.more_time, 0),
  Icons.notifications_active_outlined: (Symbols.notifications_active, 0),
  Icons.notifications_none: (Symbols.notifications, 0),
  Icons.notifications_off_outlined: (Symbols.notifications_off, 0),
  Icons.notifications_outlined: (Symbols.notifications, 0),
  Icons.notifications_paused_outlined: (Symbols.notifications_paused, 0),
  // N1 (kMachineScreen): "Bij de machine", the setting full screen.
  Icons.open_in_full: (Symbols.open_in_full, 0),
  Icons.open_in_new: (Symbols.open_in_new, 0),
  Icons.outgoing_mail: (Symbols.outgoing_mail, 0),
  Icons.payments_outlined: (Symbols.payments, 0),
  Icons.phonelink_setup_outlined: (Symbols.phonelink_setup, 0),
  Icons.place_outlined: (Symbols.location_on, 0),
  Icons.power_outlined: (Symbols.power, 0),
  Icons.route_outlined: (Symbols.route, 0),
  Icons.power_settings_new: (Symbols.power_settings_new, 0),
  // The price: a tag (was arrows around a dollar sign).
  Icons.price_change_outlined: (Symbols.sell, 0),
  Icons.privacy_tip_outlined: (Symbols.privacy_tip, 0),
  Icons.public: (Symbols.public, 0),
  Icons.qr_code_scanner: (Symbols.qr_code_scanner, 0),
  Icons.quiz_outlined: (Symbols.quiz, 0),
  // The chosen one: its dot.
  Icons.radio_button_checked: (Symbols.radio_button_checked, 1),
  Icons.radio_button_unchecked: (Symbols.radio_button_unchecked, 0),
  Icons.redeem_outlined: (Symbols.redeem, 0),
  Icons.refresh: (Symbols.refresh, 0),
  Icons.remove: (Symbols.remove, 0),
  Icons.remove_circle_outline: (Symbols.remove_circle, 0),
  Icons.restore: (Symbols.restore, 0),
  Icons.savings_outlined: (Symbols.savings, 0),
  Icons.schedule: (Symbols.schedule, 0),
  Icons.search: (Symbols.search, 0),
  Icons.security_outlined: (Symbols.security, 0),
  Icons.send: (Symbols.send, 0),
  Icons.settings_backup_restore: (Symbols.settings_backup_restore, 0),
  Icons.settings_outlined: (Symbols.settings, 0),
  Icons.share_outlined: (Symbols.share, 0),
  Icons.shield_moon: (Symbols.shield_moon, 0),
  Icons.shield_outlined: (Symbols.shield, 0),
  Icons.show_chart: (Symbols.show_chart, 0),
  Icons.solar_power_outlined: (Symbols.solar_power, 0),
  Icons.star_outline: (Symbols.star, 0),
  Icons.sync: (Symbols.sync, 0),
  Icons.table_chart_outlined: (Symbols.table_chart, 0),
  Icons.table_rows_outlined: (Symbols.table_rows, 0),
  Icons.timer_outlined: (Symbols.timer, 0),
  Icons.translate: (Symbols.translate, 0),
  Icons.travel_explore: (Symbols.travel_explore, 0),
  Icons.trending_down: (Symbols.trending_down, 0),
  Icons.trending_flat: (Symbols.trending_flat, 0),
  Icons.trending_up: (Symbols.trending_up, 0),
  Icons.tune: (Symbols.tune, 0),
  Icons.undo: (Symbols.undo, 0),
  Icons.unfold_more: (Symbols.unfold_more, 0),
  Icons.verified_outlined: (Symbols.verified, 0),
  Icons.verified_user: (Symbols.verified_user, 0),
  Icons.visibility_off_outlined: (Symbols.visibility_off, 0),
  Icons.visibility_outlined: (Symbols.visibility, 0),
  Icons.warning_amber: (Symbols.warning, 0),
  Icons.water_drop_outlined: (Symbols.water_drop, 0),
  Icons.wb_cloudy: (Symbols.wb_cloudy, 0),
  Icons.wb_sunny: (Symbols.wb_sunny, 0),
  Icons.wb_sunny_outlined: (Symbols.wb_sunny, 0),
  Icons.widgets_outlined: (Symbols.widgets, 0),
  Icons.wifi: (Symbols.wifi, 0),
  Icons.workspace_premium_outlined: (Symbols.workspace_premium, 0),
};

/// [icon] as the app draws it: as given, or with kNewLook its Material
/// Symbols glyph ([symbolFor]) and that glyph's fill.
(IconData?, double?) appIconData(IconData? icon) {
  if (!newLookEnabled || icon == null) return (icon, null);
  final s = symbolFor[icon];
  return s == null ? (icon, null) : (s.$1, s.$2);
}

/// Every icon of the app: an [Icon], drawn from one family with kNewLook
/// ([symbolFor]); without it exactly the [Icon] it was given.
class AppIcon extends StatelessWidget {
  final IconData? icon;
  final double? size;
  final double? fill;
  final double? weight;
  final double? grade;
  final double? opticalSize;
  final Color? color;
  final List<Shadow>? shadows;
  final String? semanticLabel;
  final TextDirection? textDirection;
  final bool? applyTextScaling;
  final BlendMode? blendMode;
  final FontWeight? fontWeight;

  const AppIcon(
    this.icon, {
    super.key,
    this.size,
    this.fill,
    this.weight,
    this.grade,
    this.opticalSize,
    this.color,
    this.shadows,
    this.semanticLabel,
    this.textDirection,
    this.applyTextScaling,
    this.blendMode,
    this.fontWeight,
  });

  @override
  Widget build(BuildContext context) {
    final (data, symbolFill) = appIconData(icon);
    return Icon(
      data,
      size: size,
      fill: fill ?? symbolFill,
      weight: weight,
      grade: grade,
      opticalSize: opticalSize,
      color: color,
      shadows: shadows,
      semanticLabel: semanticLabel,
      textDirection: textDirection,
      applyTextScaling: applyTextScaling,
      blendMode: blendMode,
      fontWeight: fontWeight,
    );
  }
}
