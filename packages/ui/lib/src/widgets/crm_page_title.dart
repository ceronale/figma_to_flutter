import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

class CrmPageTitle extends StatelessWidget {
  const CrmPageTitle({
    super.key,
    this.title = 'Gestión de oportunidades Mercantil Banco',
  });

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: AppColors.primaryDeep,
          ),
    );
  }
}
