import 'package:flutter/material.dart';
import 'package:pos/generated/colors.gen.dart';
import 'package:pos/shared/services/language_service.dart';
import 'package:provider/provider.dart';

class AuthLanguageSelector extends StatelessWidget {
  const AuthLanguageSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final languageService = context.watch<LanguageService>();
    final currentLang = languageService.currentLanguageCode;

    return PopupMenuButton<LanguageCode>(
      initialValue: currentLang,
      tooltip: '',
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: Colors.white,
      onSelected: (selectedLang) {
        if (selectedLang != currentLang) {
          context.read<LanguageService>().setLocale(selectedLang);
        }
      },
      itemBuilder: (context) {
        return LanguageCode.values.map((lang) {
          final isSelected = lang == currentLang;
          return PopupMenuItem<LanguageCode>(
            value: lang,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 10,
              children: [
                Container(
                  constraints: const BoxConstraints(minWidth: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.charcoal100,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    lang.displayCode,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? Colors.white : AppColors.textDark,
                    ),
                  ),
                ),
                Flexible(
                  child: Text(
                    lang.displayName,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textDark,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.charcoal100,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: AppColors.charcoal200),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            const Icon(
              Icons.language_rounded,
              color: AppColors.charcoal800,
              size: 16,
            ),
            Text(
              currentLang.displayCode,
              style: const TextStyle(
                color: AppColors.charcoal800,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.charcoal800,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}
