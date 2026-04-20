import 'package:flutter/material.dart';

class AppUtils {
  static IconData getCategoryIcon(String name) {
    final n = name.toLowerCase();
    
    // أجهزة التوجيه واللاسلكي
    if (n.contains('4g') || n.contains('router') || n.contains('توجيه') || n.contains('راوتر')) return Icons.router_outlined;
    if (n.contains('access point') || n.contains('وصول')) return Icons.wifi_tethering_outlined;
    if (n.contains('poe splitter') || n.contains('مقسم طاقة')|| n.contains('موزع إشارة ')) return Icons.alt_route_rounded;
    
    // كاميرات ومراقبة
    if (n.contains('ahd') || n.contains('camera') || n.contains('cams') || n.contains('كاميرا')) return Icons.camera_alt;
    if (n.contains('nvr') || n.contains('dvr') || n.contains('ءرق') || n.contains('تسجيل')) return Icons.video_library_outlined;
    if (n.contains('xvr') || n.contains('dvr') || n.contains('[جهاز تسحيل فيديو رقمي]') || n.contains('تسجيل')) return Icons.video_settings_rounded;
    // الصوت والأنظمة المتكاملة
    if (n.contains('kit') || n.contains('صوت') || n.contains('audio')) return Icons.settings_voice_outlined;
    
    // الكابلات والوصلات
    if (n.contains('cable') || n.contains('rj45') || n.contains('كابل') || n.contains('سلك')) return Icons.cable_outlined;
    if (n.contains('fiber') || n.contains('ftth')) return Icons.settings_ethernet_outlined;
    
    // الأنظمة الذكية والانترفون
    if (n.contains('door station') || n.contains('انترفون')) return Icons.doorbell_outlined;
    if (n.contains('security') || n.contains('امن ذكية') || n.contains('صفارة') || n.contains('انذار')) return Icons.security_outlined;
    
    // الشبكات والموزعات
    if (n.contains('switches') || n.contains('مفاتيح')) return Icons.lan_outlined;
    if (n.contains('spllitter') || n.contains('موزع')) return Icons.call_split_outlined;
    if (n.contains('خزنة') || n.contains('خزانة') || n.contains('cabinet')) return Icons.inventory_2_outlined;
    
    // أجهزة البصمة والحضور
    if (n.contains('حضور') || n.contains('بصمة') || n.contains('fingerprint')) return Icons.fingerprint_outlined;
    
    // اختبار وحساسات
    if (n.contains('اختبار') || n.contains('test') || n.contains('حساس')) return Icons.build_outlined;
    if (n.contains('طاقة') || n.contains('كهربا') || n.contains('power') || n.contains('battery')) return Icons.power_outlined;
    if (n.contains('أجهزة إنذار') || n.contains('مفتاح منزل') || n.contains('جهاز تحكم') || n.contains('حساس حركة')|| n.contains(' صفارة إنذار')) return Icons.shield_outlined;
    return Icons.category_outlined;
  }
}
