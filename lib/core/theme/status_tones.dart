import 'package:material_ui/material_ui.dart';

class StatusToneColor {
  const StatusToneColor({required this.text, required this.fill});
  final Color text;
  final Color fill;

  StatusToneColor copyWith({Color? text, Color? fill}) {
    return StatusToneColor(text: text ?? this.text, fill: fill ?? this.fill);
  }

  StatusToneColor lerp(StatusToneColor? other, double t) {
    if (other is! StatusToneColor) return this;
    return StatusToneColor(
      text: Color.lerp(text, other.text, t) ?? text,
      fill: Color.lerp(fill, other.fill, t) ?? fill,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StatusToneColor && other.text == text && other.fill == fill;
  }

  @override
  int get hashCode => Object.hash(text, fill);
}

class StatusTones extends ThemeExtension<StatusTones> {
  const StatusTones({
    required this.info,
    required this.success,
    required this.warning,
    required this.danger,
    required this.neutral,
  });

  final StatusToneColor info;
  final StatusToneColor success;
  final StatusToneColor warning;
  final StatusToneColor danger;
  final StatusToneColor neutral;

  static const light = StatusTones(
    info: StatusToneColor(text: Color(0xFF1F4FA8), fill: Color(0xFFE6EEFC)),
    success: StatusToneColor(text: Color(0xFF176B47), fill: Color(0xFFE2F3EA)),
    warning: StatusToneColor(text: Color(0xFF855000), fill: Color(0xFFFFF0D4)),
    danger: StatusToneColor(text: Color(0xFFA8241C), fill: Color(0xFFFCE8E6)),
    neutral: StatusToneColor(text: Color(0xFF47536E), fill: Color(0xFFE9ECF3)),
  );

  static const dark = StatusTones(
    info: StatusToneColor(text: Color(0xFFB7CCFF), fill: Color(0xFF20345F)),
    success: StatusToneColor(text: Color(0xFF8FDDB5), fill: Color(0xFF143B2B)),
    warning: StatusToneColor(text: Color(0xFFFFD08A), fill: Color(0xFF43300D)),
    danger: StatusToneColor(text: Color(0xFFFFB4AB), fill: Color(0xFF4E1D1A)),
    neutral: StatusToneColor(text: Color(0xFFC3CCE0), fill: Color(0xFF27314A)),
  );

  static StatusTones of(BuildContext context) {
    return Theme.of(context).extension<StatusTones>() ??
        (Theme.of(context).brightness == Brightness.dark ? dark : light);
  }

  @override
  StatusTones copyWith({
    StatusToneColor? info,
    StatusToneColor? success,
    StatusToneColor? warning,
    StatusToneColor? danger,
    StatusToneColor? neutral,
  }) {
    return StatusTones(
      info: info ?? this.info,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      neutral: neutral ?? this.neutral,
    );
  }

  @override
  StatusTones lerp(ThemeExtension<StatusTones>? other, double t) {
    if (other is! StatusTones) return this;
    return StatusTones(
      info: info.lerp(other.info, t),
      success: success.lerp(other.success, t),
      warning: warning.lerp(other.warning, t),
      danger: danger.lerp(other.danger, t),
      neutral: neutral.lerp(other.neutral, t),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StatusTones &&
        other.info == info &&
        other.success == success &&
        other.warning == warning &&
        other.danger == danger &&
        other.neutral == neutral;
  }

  @override
  int get hashCode => Object.hash(info, success, warning, danger, neutral);
}
